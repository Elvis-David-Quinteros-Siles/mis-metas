package com.mismetas.planner.domain;

import java.util.UUID;

/** Lo que se planea: cada cosa tiene dueño y la revisión de su último cambio. */
public sealed interface Planned permits Project, ProjectStep, Task, SpecialDate, DayFocus {

  UUID userId();

  int revision();

  Planned withRevision(int newRevision);
}
