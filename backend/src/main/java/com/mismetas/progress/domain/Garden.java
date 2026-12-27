package com.mismetas.progress.domain;

/** Días cumplidos de metas ya eliminadas, para que la planta no se encoja (S-65). */
public record Garden(int purgedDays, int revision) {}
