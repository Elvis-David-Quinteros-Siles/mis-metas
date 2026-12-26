package com.mismetas.reminder.application.port.in;

import java.time.LocalTime;

public record UpdateRemindersCommand(
    LocalTime morningTime, boolean morningEnabled, LocalTime eveningTime, boolean eveningEnabled) {}
