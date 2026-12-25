package com.mismetas.shared.application.port.out;

import java.time.ZoneId;
import java.util.UUID;

public interface UserTimeZonePort {

  ZoneId timeZone(UUID userId);
}
