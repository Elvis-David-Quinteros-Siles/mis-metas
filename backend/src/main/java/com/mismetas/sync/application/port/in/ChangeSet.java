package com.mismetas.sync.application.port.in;

import com.mismetas.goal.domain.CheckIn;
import com.mismetas.goal.domain.Goal;
import java.util.List;

/** Una página de cambios. Cada lista va en orden de revisión. */
public record ChangeSet(
    List<Goal> goals, List<CheckIn> checkIns, int nextRevision, boolean hasMore) {}
