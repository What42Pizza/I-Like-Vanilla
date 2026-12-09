#ifndef INCLUDE_GET_FOG_COLOR
#define INCLUDE_GET_FOG_COLOR



vec3 getFogColor(vec3 viewPos) {
	vec3 fogColorOut;
	
	#ifdef OVERWORLD
		vec3 viewDir = normalize(viewPos);
		
		#if CUSTOM_OVERWORLD_SKYBOX == 0
			const vec3 DAY_COLOR = SKY_DAY_COLOR * 0.75;
			const vec3 NIGHT_COLOR = SKY_NIGHT_COLOR * 0.25;
			const vec3 HORIZON_DAY_COLOR = SKY_HORIZON_DAY_COLOR * 0.75;
			const vec3 HORIZON_NIGHT_COLOR = SKY_HORIZON_NIGHT_COLOR * 0.25;
			const vec3 HORIZON_SUNRISE_COLOR = SKY_HORIZON_SUNRISE_COLOR;
			const vec3 HORIZON_SUNSET_COLOR = SKY_HORIZON_SUNSET_COLOR;
		#elif CUSTOM_OVERWORLD_SKYBOX == 1
			const vec3 DAY_COLOR = SKY_DAY_COLOR * 0.8;
			const vec3 NIGHT_COLOR = SKY_NIGHT_COLOR * 0.3;
			const vec3 HORIZON_DAY_COLOR = SKY_HORIZON_DAY_COLOR * 0.8;
			const vec3 HORIZON_NIGHT_COLOR = SKY_HORIZON_NIGHT_COLOR * 0.25;
			const vec3 HORIZON_SUNRISE_COLOR = SKY_HORIZON_SUNRISE_COLOR * 0.75;
			const vec3 HORIZON_SUNSET_COLOR = SKY_HORIZON_SUNSET_COLOR * 0.75;
		#endif
		
		float upDot = dot(viewDir, gbufferModelView[1].xyz);
		fogColorOut = mix(NIGHT_COLOR, DAY_COLOR, dayPercent);
		fogColorOut = mix(fogColorOut, vec3(0.05 + dayPercent * 0.4), inPaleGarden);
		upDot = max(upDot, 0.0);
		vec3 horizonColor = mix(HORIZON_NIGHT_COLOR, HORIZON_DAY_COLOR, dayPercent);
		#if CUSTOM_OVERWORLD_SKYBOX == 1
			horizonColor *= 1.0 - 0.4 * skySunriseSunsetPercent;
			fogColorOut *= 1.0 - 0.4 * skySunriseSunsetPercent;
		#endif
		horizonColor = mix(horizonColor, vec3(0.1 + 0.25 * dayPercent), inPaleGarden);
		float horizonAmount = 1.0 - upDot;
		#if USE_VANILLA_FOG_COLOR == 1
			horizonAmount = 1.0 - 0.5 * upDot;
		#endif
		#if HORIZON_FADE_STRENGTH > 0
			horizonAmount *= horizonAmount;
		#endif
		#if HORIZON_FADE_STRENGTH > 1
			horizonAmount *= horizonAmount;
		#endif
		#if HORIZON_FADE_STRENGTH > 2
			horizonAmount *= horizonAmount;
		#endif
		#if HORIZON_FADE_STRENGTH > 3
			horizonAmount *= horizonAmount;
		#endif
		#if HORIZON_FADE_STRENGTH > 4
			horizonAmount *= horizonAmount;
		#endif
		#if HORIZON_FADE_STRENGTH > 5
			horizonAmount *= horizonAmount;
		#endif
		#if FOG_BUG_RECREATION == 1
			horizonAmount = 1.0;
		#endif
		#if USE_VANILLA_FOG_COLOR == 1
			horizonAmount = 1.0 - 0.5 * upDot;
			horizonAmount = pow(horizonAmount, 2.5);
		#endif
		#if USE_VANILLA_SKY_COLOR == 1
			fogColorOut = skyColor * skyColor * sqrt(skyColor) * 0.7;
		#endif
		#if USE_VANILLA_FOG_COLOR == 1
			horizonColor = pow(fogColor, vec3(1.2)) * (1.25 - 0.35 * dayPercent);
		#endif
		fogColorOut = mix(fogColorOut, horizonColor, horizonAmount);
		
		float sunDot = dot(viewDir, sunPosition * 0.01) * 0.5 + 0.5;
		#if CUSTOM_OVERWORLD_SKYBOX == 0
			sunDot = 1.0 - (1.0 - sunDot) * (1.0 - sunDot);
		#elif CUSTOM_OVERWORLD_SKYBOX == 1
			sunDot *= sunDot;
		#endif
		
		float upDotForSS = 1.0 - upDot;
		#if SUNRISE_SUNSET_FADE_STRENGTH > 0
			upDotForSS *= upDotForSS;
		#endif
		#if SUNRISE_SUNSET_FADE_STRENGTH > 1
			upDotForSS *= upDotForSS;
		#endif
		#if SUNRISE_SUNSET_FADE_STRENGTH > 2
			upDotForSS *= upDotForSS;
		#endif
		upDotForSS = 1.0 - upDotForSS;
		sunDot *= percentThrough(upDotForSS * (1.0 - SUNRISE_SUNSET_TOP_HEIGHT * 0.5), 1.0, SUNRISE_SUNSET_BOTTOM_HEIGHT);
		sunDot *= skySunriseSunsetPercent;
		sunDot *= 1.0 - 0.5 * inPaleGarden;
		fogColorOut = mix(fogColorOut, sunAngle > 0.25 && sunAngle < 0.75 ? HORIZON_SUNSET_COLOR : HORIZON_SUNRISE_COLOR, sunDot);
		
		float rainAmount = rainStrength * SKY_WEATHER_DESATURATION;
		rainAmount *= 1.0 - (1.0 - dayPercent) * (1.0 - dayPercent);
		fogColorOut = mix(fogColorOut, vec3(0.8, 0.9, 1.0) * SKY_WEATHER_BRIGHTNESS * dayPercent, rainAmount);
		
		fogColorOut *= 2.0/3.0;
		fogColorOut = min(fogColorOut, 1.0);
		fogColorOut = 1.0 - (fogColorOut - 1.0) * (fogColorOut - 1.0);
		fogColorOut *= 3.0/2.0 * 1.2;
		fogColorOut *= 0.3 + 0.7 * dayPercent;
		
		#if UNDERGROUND_FOG_COLOR_TYPE == 1
			#define FOG_COLOR fogColor
		#elif UNDERGROUND_FOG_COLOR_TYPE == 2
			#define FOG_COLOR vec3(UNDERGROUND_FOG_BRIGHTNESS * 0.5)
		#endif
		#if UNDERGROUND_FOG_CONDITION == 1
			fogColorOut = mix(FOG_COLOR, fogColorOut, smootherEyeBrightness.y);
		#elif UNDERGROUND_FOG_CONDITION == 2
			fogColorOut = mix(FOG_COLOR, fogColorOut, positionalUndergroundDarkness);
		#endif
		
	#elif defined NETHER
		
		// important: must stay the same as in /utils/getSkyColor.glsl
		fogColorOut = fogColor;
		fogColorOut = mix(vec3(getLum(fogColorOut)), fogColorOut, NETHER_SKY_FOG_SATURATION);
		fogColorOut = NETHER_SKY_BASE_COLOR + NETHER_SKY_FOG_INFLUENCE * fogColorOut;
		fogColorOut *= NETHER_SKY_TINT_COLOR;
		
	#elif defined END
		
		#if CUSTOM_END_SKYBOX == 0
			vec3 worldDir = mat3(gbufferModelViewInverse) * normalize(viewPos) * 70.0 + cameraPosition / 16.0 + frameTimeCounter / 4.0;
			float brightness = 0.0;
			brightness += valueNoise(worldDir * 0.125) * 0.5;
			brightness += valueNoise(worldDir * 0.25 ) * 0.25;
			brightness *= (0.5 + 0.25 + 0.125 + 0.0625) / (0.5 + 0.25); // normalize brightness to be the same as getSkyColor
			//brightness += valueNoise(worldDir * 0.5  ) * 0.125;
			//brightness += valueNoise(worldDir * 1.0  ) * 0.0625;
			fogColorOut = mix(END_SKY_COLOR * 0.5, END_STATIC_COLOR, brightness * 0.5);
		#elif CUSTOM_END_SKYBOX == 1
			fogColorOut = vec3(0.0);
		#endif
		
	#endif
	
	// important: must stay the same as in /utils/getSkyColor.glsl
	if (isEyeInWater == 1) {
		fogColorOut = fogColor;
		fogColorOut = mix(vec3(getLum(fogColorOut)), fogColorOut, WATER_VANILLA_FOG_SATURATION);
		fogColorOut = WATER_FOG_BASE_COLOR + WATER_VANILLA_FOG_INFLUENCE * fogColorOut;
		fogColorOut *= WATER_FOG_TINT_COLOR;
	} else if (isEyeInWater == 2) {
		fogColorOut = LAVA_FOG_COLOR * (0.2 + 0.8 * max(dayPercent, eyeBrightnessSmooth.x / 240.0));
	} else if (isEyeInWater == 3) {
		fogColorOut = POWDERED_SNOW_FOG_COLOR * (0.2 + 0.8 * max(dayPercent, eyeBrightnessSmooth.x / 240.0));
	}
	
	return fogColorOut;
	
}



#endif
