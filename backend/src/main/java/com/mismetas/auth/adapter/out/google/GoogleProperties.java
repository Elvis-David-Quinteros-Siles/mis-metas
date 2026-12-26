package com.mismetas.auth.adapter.out.google;

import java.net.URI;
import org.springframework.boot.context.properties.ConfigurationProperties;

/** {@code clientId} es público: identifica al servidor ante Google, no es una clave. */
@ConfigurationProperties("mismetas.google")
record GoogleProperties(String clientId, URI keysUrl) {}
