package com.th3on3guy.stick

/**
 * Design A, "Stick · Compact". Keeps the original class name so widgets
 * placed before the five designs existed keep working.
 */
class StickWidgetProvider : StickDesignProvider(Design.COMPACT)

/** Design B, "Stick · Big number". */
class StickBigWidgetProvider : StickDesignProvider(Design.BIG)

/** Design C, "Stick · Week". */
class StickWeekWidgetProvider : StickDesignProvider(Design.WEEK)

/** Design D, "Stick · Milestone". */
class StickRingWidgetProvider : StickDesignProvider(Design.RING)

/** Design E, "Stick · Card". */
class StickCardWidgetProvider : StickDesignProvider(Design.CARD)
