package com.mismetas.auth.adapter.in.rest;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("mismetas.auth-limits")
record AuthLimitProperties(Duration window, int perAddress, int perAccount) {}
