package com.mismetas.journal.domain;

import java.util.UUID;

/** Lo que la persona escribe sobre sí misma. Sus textos no van a ningún registro (RNF-15). */
public sealed interface Entry permits DayNote, MonthReview, Letter, Win {

  int MAX_TEXT = 500;

  UUID userId();

  int revision();

  Entry withRevision(int newRevision);
}
