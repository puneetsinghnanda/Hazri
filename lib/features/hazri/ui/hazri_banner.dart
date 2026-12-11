import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/time/date_format.dart';
import '../domain/hazri.dart';

// Designs 58 and 59's separate hazri card went on 2026-12-11 (owner, design
// 2B): whether today's hazri is marked is now said in one line under the
// week card's dots on Today (05-today T1, T12). The line is this.

/// "Marked at 5:52 AM, with Japji Sahib".
///
/// The bani's name comes from the content database and is never typed here
/// (CLAUDE.md rule 3). Until it has loaded, or for a bani this build does not
/// carry, the time alone is said rather than a slug or a guess.
String hazriLine(BuildContext context, WidgetRef ref, Hazri hazri) {
  final l = L.of(context);
  final at = hazri.markedAt;
  if (at == null) return l.hazriHow;
  final time = HazriDates.of(context).time(at);

  if (hazri.bySimran) return l.hazriMarkedAtWith(time, l.hazriSimran);

  final banis = ref.watch(banisProvider).value;
  final bani = banis?.where((b) => b.id == hazri.baniId).firstOrNull;
  if (bani == null) return l.hazriMarkedAt(time);
  return l.hazriMarkedAtWith(time, bani.name(l.localeName));
}
