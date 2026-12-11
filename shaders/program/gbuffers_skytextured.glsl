in_out vec2 texcoord;



#ifdef FSH

void main() {
	
	vec4 color = texture2D(texture, texcoord);
	#ifdef CUSTOM_SKYBOX
		color.rgb *= color.rgb;
	#endif
	
	
	#if defined OVERWORLD && CUSTOM_OVERWORLD_SKYBOX == 0
		
		// increase opacity (the color is literally just added to the buffer, not mixed, so you have to increase the brightness for "more opacity")
		color.rgb = 1.0 - color.rgb;
		if (sunPosition.z < 0.0) {
			color.rgb = pow(color.rgb, vec3((VANILLA_SUN_OPACITY - 1.0) * 0.5 + 1.0));
		} else {
			color.rgb = pow(color.rgb, vec3((VANILLA_MOON_OPACITY - 1.0) * 0.5 + 1.0));
		}
		color.rgb = 1.0 - color.rgb;
		
		color.rgb *= (sunPosition.z < 0.0 ? VANILLA_SUN_BRIGHTNESS : VANILLA_MOON_BRIGHTNESS) * 1.5;
		color.rgb *= 1.0 - SUN_MOON_WEATHER_OPACITY_DECREASE * rainStrength;
		
	#endif
	
	
	#if defined END && CUSTOM_END_SKYBOX == 0
		discard;
	#endif
	
	
	/* DRAWBUFFERS:5 */
	#if DO_COLOR_CODED_GBUFFERS == 1
		color = vec4(1.0, 1.0, 0.0, 1.0);
	#endif
	color *= 0.5;
	gl_FragData[0] = color;
	
}

#endif



#ifdef VSH

#include "/utils/projections.glsl"
#if TAA_ENABLED == 1
	#include "/lib/taa_jitter.glsl"
#endif

void main() {
	texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
	
	
	#if PROJECTION_TYPE == 2
		vec4 playerPos4 = gbufferModelViewInverse * gbufferProjectionInverse * ftransform();
		vec3 playerPos = playerPos4.xyz / playerPos4.w;
		playerPos *= 5;
		gl_Position = viewToNdc(mat3(gbufferModelView) * playerPos);
		gl_Position.z = gl_Position.w;
	#else
		gl_Position = ftransform();
	#endif
	
	
	#if TAA_ENABLED == 1 && !defined END
		doTaaJitter(gl_Position.xy);
	#endif
	
	
}

#endif
