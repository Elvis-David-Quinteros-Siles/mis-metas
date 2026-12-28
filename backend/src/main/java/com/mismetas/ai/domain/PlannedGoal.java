package com.mismetas.ai.domain;

/** Un lugar en el orden del día (RF-23.6). {@code goalNumber} viene de {@link GoalWeek#day}. */
public record PlannedGoal(int goalNumber, boolean useMinimal) {}
