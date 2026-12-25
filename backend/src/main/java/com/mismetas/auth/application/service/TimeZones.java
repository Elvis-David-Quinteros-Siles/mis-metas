package com.mismetas.auth.application.service;

import com.mismetas.auth.application.port.in.InvalidTimeZoneException;
import java.time.ZoneId;

final class TimeZones {

  static ZoneId parse(String timeZone) {
    if (timeZone == null || !ZoneId.getAvailableZoneIds().contains(timeZone)) {
      throw new InvalidTimeZoneException();
    }
    return ZoneId.of(timeZone);
  }

  private TimeZones() {}
}
