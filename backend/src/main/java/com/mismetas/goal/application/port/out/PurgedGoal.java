package com.mismetas.goal.application.port.out;

import java.util.UUID;

/** Lo único que queda de una meta eliminada (S-16). */
public record PurgedGoal(UUID goalId, int revision) {}
