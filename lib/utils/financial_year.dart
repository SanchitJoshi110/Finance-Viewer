import 'package:flutter/material.dart';
import '../models/financial_year_option.dart';

/// Default period to show when the statement first opens for
/// [financialYear]: its real start to today, or the whole year if today
/// falls outside it (a past financial year).
DateTimeRange defaultPeriodFor(FinancialYearOption financialYear) {
  final now = DateTime.now();
  final start = financialYear.dtFrom;
  final end = financialYear.dtTo;
  final effectiveEnd = now.isBefore(start) ? start : (now.isAfter(end) ? end : now);
  return DateTimeRange(start: start, end: effectiveEnd);
}

/// A short window (default 2 days: yesterday through today) — loading a
/// full-year register over a mobile connection is slow, so screens with a
/// large per-financial-year dataset (Invoices, Item Stock Ledger) open on
/// just this much and let their date-range picker widen it. [daysBack]
/// controls how far back the window starts (Invoices uses the default
/// 1-day-back/2-day window; Item Stock Ledger uses 7 days back). For any
/// other (past or future) selected financial year, "N days back from
/// today" would fall outside its bounds or land meaninglessly at its tail
/// end, so it opens on the year's first N+1 days (starting 1st April)
/// instead.
DateTimeRange defaultShortPeriodFor(FinancialYearOption financialYear, {int daysBack = 1}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = financialYear.dtFrom;
  final end = financialYear.dtTo;

  if (today.isBefore(start) || today.isAfter(end)) {
    final windowEnd = start.add(Duration(days: daysBack));
    return DateTimeRange(start: start, end: windowEnd.isAfter(end) ? end : windowEnd);
  }

  final windowStart = today.subtract(Duration(days: daysBack));
  return DateTimeRange(start: windowStart.isBefore(start) ? start : windowStart, end: today);
}
