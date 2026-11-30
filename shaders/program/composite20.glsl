in_out vec2 texcoord;

#if AUTO_EXPOSURE_ENABLED == 1
	flat in_out float autoExposureMult;
	flat in_out float autoExposureBrightness;
#endif



#ifdef FSH

#if AUTO_EXPOSURE_ENABLED == 1
	const bool colortex0MipmapEnabled = true;
#endif

#if SHARPENING_ENABLED == 1 || KUWAHARA_ENABLED == 1 || BLOOM_ENABLED == 1
	#include "/utils/depth.glsl"
#endif
#if KUWAHARA_ENABLED == 1
	#include "/lib/kuwahara.glsl"
#endif
#if SHARPENING_ENABLED == 1
	#include "/lib/sharpening.glsl"
#endif
#include "/lib/color_correction.glsl"
#if COLORBLIND_MODE != 0
	#include "/lib/colorblindness.glsl"
#endif
#include "/lib/super_secret_settings/super_secret_settings.glsl"
#if HSV_POSTERIZE_ENABLED == 1
	#include "/lib/hsv_posterize.glsl"
#endif

void main() {
	
	float depth = texelFetch(DEPTH_BUFFER_WO_TRANS, texelcoord, 0).r;
	
	#if KUWAHARA_ENABLED == 1
		vec3 color = texelFetch(MAIN_TEXTURE, texelcoord, 0).rgb * 2.0;
		color = doKuwaharaEffect(color, MAIN_TEXTURE, depth) * 2.0;
	#else
		vec3 color = texelFetch(MAIN_TEXTURE, texelcoord, 0).rgb * 2.0;
	#endif
	
	
	
	// ======== SHARPENING ======== //
	
	#if SHARPENING_ENABLED == 1
		doSharpening(color, depth);
	#endif
	
	
	
	// ======= BLOOM ======== //
	
	#if BLOOM_ENABLED == 1
		vec3 bloomAddition = vec3(0.0);
		bloomAddition += texture2D(BLOOM_TEXTURE, min(texcoord * 8.0 / 27.0, vec2(8.0/27.0) - pixelSize * 2.0)).rgb;
		#if HORROR_MODE == 0
			bloomAddition *= 8.0;
			float dither = bayer64(gl_FragCoord.xy);
			dither = fract(dither + 1.61803398875 * mod(float(frameCounter), 3600.0));
			float bloomSizeMult = 0.02 * BLOOM_SIZE / sqrt(toBlockDepth(depth) + 10.0) * mix(0.5, 1.5, dither);
			bloomAddition += texture2D(BLOOM_TEXTURE, min(texcoord * 8.0 / 27.0 + bloomSizeMult * vec2( invAspectRatio,  0.0), vec2(8.0/27.0) - pixelSize * 2.0)).rgb;
			bloomAddition += texture2D(BLOOM_TEXTURE, min(texcoord * 8.0 / 27.0 + bloomSizeMult * vec2( 0.0           ,  1.0), vec2(8.0/27.0) - pixelSize * 2.0)).rgb;
			bloomAddition += texture2D(BLOOM_TEXTURE, min(texcoord * 8.0 / 27.0 + bloomSizeMult * vec2(-invAspectRatio,  0.0), vec2(8.0/27.0) - pixelSize * 2.0)).rgb;
			bloomAddition += texture2D(BLOOM_TEXTURE, min(texcoord * 8.0 / 27.0 + bloomSizeMult * vec2( 0.0           , -1.0), vec2(8.0/27.0) - pixelSize * 2.0)).rgb;
			bloomAddition *= 1.0/12.0;
		#endif
		bloomAddition = sqrt(bloomAddition);
		#ifdef OVERWORLD
			const float bloomAmount = BLOOM_OVERWORLD_AMOUNT * 0.7;
		#endif
		#ifdef NETHER
			const float bloomAmount = BLOOM_NETHER_AMOUNT * 0.7;
		#endif
		#ifdef END
			const float bloomAmount = BLOOM_END_AMOUNT * 0.7;
		#endif
		#if HORROR_MODE == 1
			color = bloomAddition * 0.8;
		#else
			#if BLOOM_STYLE == 1
				bloomAddition *= 1.0 - getLum(color);
			#elif BLOOM_STYLE == 2
				bloomAddition *= 0.5;
			#endif
			color += bloomAddition * bloomAmount;
			//color = bloomAddition * 1.5;
		#endif
	#endif
	
	
	
	// ======== Low Light Noise ======== //
	
	float lowLightStrength = eyeBrightnessSmooth.y / 240.0 * mix(0.6, 1.0, ambientMoonPercent);
	float invLum = 1.0 - getLum(color);
	lowLightStrength *= invLum;
	lowLightStrength *= invLum;
	#if LOW_LIGHT_DESATURATION > 0
		color = mix(color, vec3(getLum(color)), lowLightStrength * (LOW_LIGHT_DESATURATION / 100.0));
	#endif
	#if LOW_LIGHT_CONTRAST < 0
		color = mix(color, vec3(0.02, 0.018, 0.015), lowLightStrength * (LOW_LIGHT_CONTRAST / -100.0));
	#endif
	#if LOW_LIGHT_STATIC_STRENGTH > 0
		color += texelFetch(noisetex, (ivec2(vec2(texelcoord) / viewHeight * 540.0) + int(frameTimeCounter * 24.0) * ivec2(51, 71)) & 127, 0).b * lowLightStrength * (LOW_LIGHT_STATIC_STRENGTH / 100.0 / 50.0);
	#endif
	
	
	
	// ======== COLOR CORRECTION & TONE MAPPING ======== //
	
	#if AUTO_EXPOSURE_ENABLED == 1
		color *= autoExposureMult;
	#endif
	#if HORROR_MODE == 1
		color *= 1.5;
	#endif
	doColorCorrection(color);
	#if COLORBLIND_MODE != 0
		applyColorblindnessCorrection(color);
	#endif
	
	
	
	// ======== SUPER SECRET SETTINGS ======== //
	
	doSuperSecretSettings(color);
	
	
	
	// ======== HSV POSTERIZE ======== //
	
	#if HSV_POSTERIZE_ENABLED == 1
		doHsvPosterize(color, depth);
	#endif
	
	
	
	// ======== VIGNETTE ======== //
	
	#if (VIGNETTE_ENABLED == 1 && !defined END) || HEALTH_EFFECT_ENABLED == 1 || DAMAGE_EFFECT_ENABLED == 1
		float vignetteAmount = length(texcoord - 0.5) * VIGNETTE_SCALE;
		#if VIGNETTE_ENABLED == 1 && !defined END
			color *= 1.0 - vignetteAmount * mix(VIGNETTE_AMOUNT_UNDERGROUND, VIGNETTE_AMOUNT_SURFACE, eyeBrightnessSmooth.y / 240.0);
		#endif
		#if HEALTH_EFFECT_ENABLED == 1
			float healthEffectAmount = 1.0 - smoothPlayerHealth;
			healthEffectAmount *= healthEffectAmount;
			healthEffectAmount *= vignetteAmount * HEALTH_EFFECT_STRENGTH * 0.7;
			color.gb *= 1.0 - healthEffectAmount;
			color.r += healthEffectAmount * 0.4;
		#endif
		#if DAMAGE_EFFECT_ENABLED == 1
			float damageEffectAmount = damageAmount;
			damageEffectAmount *= vignetteAmount * DAMAGE_EFFECT_STRENGTH * 0.5;
			color.gb *= 1.0 - damageEffectAmount;
			color.r += damageEffectAmount * 0.2;
		#endif
	#endif
	
	
	
	// super secret settings
	#if SSS_INVERT == 1
		color = 1.0 - color;
	#endif
	
	
	
	#if BSL_MODE == 1
		color = pow(color, vec3(1.1));
		color = mix(vec3(0.05), vec3(0.95), color);
		color += vec3(0.0, 0.02, 0.05);
	#endif
	
	
	
	//if (texcoord.y < 0.1) {
	//	if (texcoord.x < 0.5) {
	//		color = vec3(0.5);
	//	} else {
	//		color = vec3(autoExposureMult * 0.5);
	//	}
	//}
	
	
	
	#if AUTO_EXPOSURE_ENABLED == 1
		if (gl_FragCoord.x + gl_FragCoord.y < 1.1) depth = autoExposureBrightness;
	#endif
	
	color += (fract(52.9829189 * fract(0.06711056 * gl_FragCoord.x + 0.00583715 * gl_FragCoord.y + 0.0003181 * frameCounter)) - 0.5) / 255.0;
	
	/* DRAWBUFFERS:07 */
	gl_FragData[0] = vec4(color, 1.0);
	gl_FragData[1] = vec4(depth, 0.0, 0.0, 1.0);
	
}

#endif



#ifdef VSH

void main() {
	gl_Position = ftransform();
	texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
	
	
	
	#if AUTO_EXPOSURE_ENABLED == 1
		vec3 screenAverage = texture2DLod(MAIN_TEXTURE, vec2(0.0), 10000.0).rgb * 2.0;
		float screenBrightness = getLum(screenAverage);
		float prevBrightness = texelFetch(PREV_DEPTH_TEXTURE, ivec2(0), 0).r;
		autoExposureBrightness = mix(prevBrightness, screenBrightness, 1.0 - pow(1.0 - 0.6, frameTime));
		autoExposureMult = 0.75 / mix(1.0, autoExposureBrightness, AUTO_EXPOSURE_STRENGTH);
	#endif
	
	
	
	#if COLORED_LIGHTING_ENABLED == 1
		if (texcoord.x > 10.0) {
			// sampling form shadowtex0 seems to be necessary (for colored lighting) so that Iris/Optifine doesn't disable shadow rendering
			// the if statement makes sure this never runs
			gl_Position.z += texture2D(shadowtex0, vec2(0.0)).r * 0.5;
		}
	#endif
	
	
	
}

#endif
