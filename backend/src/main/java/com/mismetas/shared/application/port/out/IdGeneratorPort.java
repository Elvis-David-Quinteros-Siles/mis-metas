package com.mismetas.shared.application.port.out;

import java.util.UUID;

/** Genera identificadores UUIDv7. */
public interface IdGeneratorPort {

  UUID newId();
}
