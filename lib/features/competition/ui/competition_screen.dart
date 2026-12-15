import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_icon.dart';
import '../../profile/domain/profile.dart';
import '../../quiz/ui/quiz_widgets.dart' show cityName;
import 'comp_board_screen.dart' show CompPodium;
import '../../../core/widgets/surfaces.dart';
import '../../profile/data/profile_controller.dart';
import '../../audio/data/audio_controller.dart';
import '../../play/data/rate_controller.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';
import 'comp_invite.dart' show shareCompInvite;
import '../../../core/settings/settings_controller.dart';
import '../../live/data/live_controller.dart';
import '../../noor/data/noor_controller.dart';
import '../../noor/domain/noor_tour.dart';
import '../../noor/ui/noor_ask.dart';
import '../../noor/ui/noor_bubble.dart';
import '../../noor/ui/noor_spot.dart';
import '../../simran/data/simran_controller.dart';

/// The competition's page (QC14, design P1, owner 2026-12-11): a maroon hero
/// with three figures (before the rounds: starts in, rounds, prizes; from the
/// first round: my points, my place, how many play), the prizes as a podium
/// with the certificate for all said once under it, the rounds as a dated
/// timeline, How it works as six tiles, and Invite family at the foot.
class CompetitionScreen extends ConsumerStatefulWidget {
  const CompetitionScreen({super.key});

  @override
  ConsumerState<CompetitionScreen> createState() => _CompetitionScreenState();
}

class _CompetitionScreenState extends ConsumerState<CompetitionScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => ref.read(competitionProvider.notifier).refresh());
    _rateSoon();
    // NR2 reads whether anything is playing; held open so the answer is
    // there when the page opens.
    ref.listenManual(playbackStateProvider, (_, _) {});
    _noor;
    _noorSoon();
  }

  Timer? _rateTimer;

  /// 22-noor §7: the wait before NR1, the page's scroll, and each lit part's
  /// key so the page can scroll to it.
  Timer? _noorWait;
  final _scroll = ScrollController();
  final _spots = <String, GlobalKey>{};

  /// Kept from [initState]: the page may not look the controller up once
  /// it is leaving the tree.
  late final NoorTourController _noor = ref.read(noorTourProvider.notifier);

  @override
  void dispose() {
    // NR11: leaving the page ends its tour.
    final noor = _noor;
    if (noor.playing(NoorTour.competition)) Future.microtask(noor.close);
    WidgetsBinding.instance.removeObserver(this);
    _rateTimer?.cancel();
    _noorWait?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // NR11: Noor pauses when the app goes to the background.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      if (ref.read(noorTourProvider).only(NoorTour.competition).running) {
        unawaited(ref.read(noorTourProvider.notifier).pause());
      }
    }
  }

  /// NR1 on this page (§7): once, a moment after it first opens with the
  /// competition loaded, at a calm moment.
  void _noorSoon() {
    _noorWait?.cancel();
    _noorWait = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      if (ref.read(competitionProvider).competition == null) return _noorSoon();
      if (!ref.read(noorTourProvider.notifier).seenOf(NoorTour.competition) && _calm()) unawaited(_startNoor());
    });
  }

  /// NR2: nothing playing or sitting, nothing over the page.
  bool _calm() {
    if (!mounted) return false;
    if (!ref.read(settingsProvider).onboardingDone) return false;
    if (ref.read(playbackStateProvider).value?.playing ?? false) return false;
    if (ref.read(liveListenerProvider) != null) return false;
    if (ref.read(simranSessionProvider).active) return false;
    if (ref.read(noorTourProvider).running) return false;
    return ModalRoute.of(context)?.isCurrent ?? true;
  }

  Future<void> _startNoor() async {
    if (ref.read(noorTourProvider).running) return;
    await ref.read(noorTourProvider.notifier).start(NoorTour.competition);
  }

  /// §7: the page scrolls to each part as Noor lights it, and back to the
  /// top when the tour ends (NR8).
  void _onNoor(NoorTourState? was, NoorTourState now) {
    if (now.tour != NoorTour.competition) return;
    if (was?.cue == now.cue && was?.running == now.running) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final spot = now.cue == null ? null : _spots[now.cue]?.currentContext;
      if (!now.running) {
        if (_scroll.hasClients) unawaited(_scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut));
      } else if (spot != null) {
        unawaited(Scrollable.ensureVisible(spot, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut, alignment: 0.3));
      }
    });
  }

  /// A part of the page Noor lights (§7).
  Widget _spot(String id, Widget child, {double radius = 18}) =>
      NoorSpot(key: _spots.putIfAbsent(id, GlobalKey.new), ids: {id}, radius: radius, child: child);

  int _roundsPlayed(CompView view) => (view.me?.rounds.values ?? const <CompMyRound>[]).where((r) => r.done).length;

  /// RA8: Play's rating card after the second round and once the answers are
  /// out, with this page on top (back from the round, nothing over it) and
  /// nothing playing. Looks again every 2 s while a moment is due.
  void _rateSoon() {
    _rateTimer?.cancel();
    _rateTimer = Timer(const Duration(seconds: 2), () => unawaited(_rateMoment()));
  }

  Future<void> _rateMoment() async {
    if (!mounted) return;
    final view = ref.read(competitionProvider);
    final comp = view.competition;
    if (comp == null) return;
    final rate = ref.read(rateControllerProvider);
    final played = _roundsPlayed(view);
    if (rate.compMoment(compId: comp.id, phase: view.phase, roundsPlayed: played) == null) return;
    final onTop = ModalRoute.of(context)?.isCurrent ?? true;
    final playing = ref.read(playbackStateProvider).value?.playing ?? false;
    if (!onTop || playing) {
      _rateSoon();
      return;
    }
    await rate.maybeAskForCompetition(calm: true, compId: comp.id, phase: view.phase, roundsPlayed: played);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(competitionProvider, (_, _) => _rateSoon());
    ref.listen(noorTourProvider, _onNoor);
    final noor = ref.watch(noorTourProvider).only(NoorTour.competition);
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    final c = context.colors;
    final l = L.of(context);
    if (comp == null) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(backgroundColor: c.bg, elevation: 0),
        body: Center(child: CircularProgressIndicator(color: c.kesri)),
      );
    }
    final language = Localizations.localeOf(context).languageCode;
    final dates = HazriDates.of(context);
    final me = view.me;
    final hasProfile = ref.watch(profileProvider) != null;
    final max = comp.rounds.length * comp.questions * 10;
    final phase = view.phase;
    final before = phase == CompPhase.upcoming || phase == CompPhase.promo;
    final top = MediaQuery.paddingOf(context).top;
    final now = ref.watch(clockProvider).now();
    final range = l.compDateRange(dates.dayMonth(dateOfDay(comp.firstDay)), dates.dayMonth(dateOfDay(comp.lastDay)));

    Widget stat(String label, String value, {String? small}) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(
                text: value,
                style: HazriText.display22.copyWith(color: CompColors.gold, fontSize: 19),
                children: [
                  if (small != null)
                    TextSpan(text: small, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7))),
                ],
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );

    // QC18b: a round already gone and none played yet: say how many are left.
    final todays = view.todaysRound;
    final playedAny = (me?.rounds.values ?? const <CompMyRound>[]).any((r) => r.done);
    final lateLeft = phase == CompPhase.live && todays != null && todays.n > 1 && !playedAny
        ? comp.rounds.where((r) => r.n >= todays.n).length
        : null;

    // QC20, design W1: once the answers are out, the winners on the header.
    final over = phase == CompPhase.results || phase == CompPhase.past;
    final overall = over ? ref.watch(compBoardProvider((comp.id, 'all'))).value : null;
    final winners = overall != null && overall.rows.isNotEmpty ? overall.rows.take(3).toList() : null;
    final myPlace = over && hasProfile && me != null && me.ranked ? me.place : null;
    final won = myPlace != null && myPlace >= 1 && myPlace <= 3 ? myPlace : null;

    final startsIn = istDayStart(comp.firstDay).difference(now.toUtc());
    final daysLeft = startsIn.isNegative ? 0 : (startsIn.inHours / 24).ceil();

    final header = Container(
      decoration: const BoxDecoration(
        gradient: CompColors.maroonGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(HazriSize.gutter, top + 8, HazriSize.gutter, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
                child: IconButton(
                  tooltip: l.actionBack,
                  onPressed: () => context.canPop() ? context.pop() : context.go(Routes.today),
                  icon: const AppIcon(HazriIconData.chevronLeft, size: 20, color: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
              // §7, NR13: Noor's gold "?" in the top bar, before Invite.
              if (!noor.running)
                NoorAskButton(
                  label: l.noorCompAsk,
                  size: 32,
                  seen: ref.read(noorTourProvider.notifier).seenOf(NoorTour.competition),
                  onTap: _startNoor,
                ),
              const SizedBox(width: 4),
              Flexible(
                child: _spot(
                  'c-invite-top',
                  radius: 12,
                  TextButton.icon(
                    onPressed: () => shareCompInvite(context, ref, comp),
                    icon: const Icon(Icons.share, size: 16),
                    label: Text(l.compInviteFamily, maxLines: 1, overflow: TextOverflow.ellipsis),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const CompFlames(size: 20),
          const SizedBox(height: 8),
          _spot(
            'c-title',
            radius: 12,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          Text(
            (over ? [l.compWinnersAnnounced, dates.dayMonth(dateOfDay(comp.answersDay))] : [l.compEyebrow, range])
                .followedBy([if (comp.test) l.compTest])
                .join(' · ')
                .toUpperCase(),
            style: HazriText.eyebrow.copyWith(color: CompColors.gold, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(comp.title.of(language), style: HazriText.display26.copyWith(color: Colors.white, height: 1.1)),
          if (!comp.subtitle.isEmpty) ...[
            const SizedBox(height: 4),
            Text(comp.subtitle.of(language), style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
          ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (winners != null)
            CompPodium(
              key: const ValueKey('comp-winners'),
              rows: winners,
              city: (r) => cityName(ref, r.cityId, language, typed: r.cityName),
              inHeader: true,
            )
          else
            Row(
            children: before
                ? [
                    stat(l.compStartsInLabel, l.compInDays(daysLeft)),
                    const SizedBox(width: 7),
                    stat(l.compRounds, '${comp.rounds.length}'),
                    const SizedBox(width: 7),
                    stat(l.compPrizes, l.compTop3),
                  ]
                : [
                    stat(l.compPointsLabel, '${me?.points ?? 0}', small: ' / $max'),
                    const SizedBox(width: 7),
                    stat(l.compPlaceLabel, me?.place == null || !me!.ranked ? '–' : '#${me.place}'),
                    const SizedBox(width: 7),
                    stat(l.compPlayingLabel, '${comp.players}'),
                  ],
          ),
        ],
      ),
    );

    // §7: the round Noor points to, today's or else the first still to come.
    final pointed = todays ?? comp.rounds.where((r) => !(me?.rounds[r.n]?.done ?? false)).firstOrNull;

    final screen = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.bg,
        body: PhoneWidth(
          child: RefreshIndicator(
            onRefresh: () => ref.read(competitionProvider.notifier).refresh(),
            child: ListView(
              controller: _scroll,
              // Room under the last card for Noor (design 149).
              padding: EdgeInsets.only(bottom: noor.running ? 200 : 0),
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 14, HazriSize.gutter, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!hasProfile) ...[
                        HazriCard(
                          colour: c.kesriSoft,
                          onTap: () => context.push(Routes.profileSetup),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.compMakeCard, style: HazriText.bodyStrong.copyWith(color: c.kesriInk)),
                              const SizedBox(height: 4),
                              Text(l.compNoCardNote, style: HazriText.bodySmall.copyWith(color: c.ink2)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (won != null) ...[
                        _WinnerCard(comp: comp, place: won, language: language, profile: ref.watch(profileProvider)!),
                        const SizedBox(height: 12),
                      ],
                      if (phase == CompPhase.results || phase == CompPhase.past) ...[
                        Row(
                          children: [
                            Expanded(
                              child: PrimaryButton(label: l.compAnswers, onPressed: () => context.push(Routes.compAnswers)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: PrimaryButton(
                                label: l.compLeaderboard,
                                secondary: true,
                                onPressed: () => context.push(Routes.compBoard()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      _spot('c-prizes', _PrizesCard(comp: comp, language: language)),
                      const SizedBox(height: 8),
                      _spot('c-cert', radius: 14, Material(
                        color: c.sageSoft,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => context.push(Routes.compCertificate),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                Icon(Icons.workspace_premium, size: 18, color: c.sage),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    lateLeft != null ? l.compLateJoin(lateLeft) : l.compCertForAll,
                                    key: lateLeft != null ? const ValueKey('comp-late-join') : null,
                                    style: HazriText.captionStrong.copyWith(color: c.sage, fontSize: 13),
                                  ),
                                ),
                                Text('${l.compSee} ›', style: HazriText.captionStrong.copyWith(color: c.sage, fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      )),
                      const SizedBox(height: 12),
                      _spot('c-rounds', HazriCard(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(l.compRounds, style: HazriText.sectionTitle.copyWith(color: c.ink))),
                                if (phase == CompPhase.live)
                                  TextButton(
                                    onPressed: () => context.push(Routes.compBoard()),
                                    child: Text('${l.compLeaderboard} ›', style: HazriText.captionStrong.copyWith(color: c.kesriInk)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final r in comp.rounds)
                              r == pointed
                                  ? _spot(
                                      'c-today',
                                      radius: 12,
                                      _RoundStep(round: r, view: view, language: language, last: r == comp.rounds.last, now: now),
                                    )
                                  : _RoundStep(round: r, view: view, language: language, last: r == comp.rounds.last, now: now),
                          ],
                        ),
                      )),
                      const SizedBox(height: 18),
                      Text(l.compHowItWorks, style: HazriText.sectionTitle.copyWith(color: c.ink)),
                      const SizedBox(height: 8),
                      _HowTiles(
                        spot: _spot,
                        tiles: [
                          (Icons.calendar_today, l.compHowRoundTitle, l.compHowRoundSub, null),
                          (Icons.help_outline, l.compHowQTitle(comp.questions), l.compHowQSub, 'c-five'),
                          (Icons.timer_outlined, l.compHowSecTitle(comp.seconds), l.compHowSecSub, 'c-seconds'),
                          (Icons.looks_one_outlined, l.compHowTryTitle, l.compHowTrySub(dates.dayMonth(dateOfDay(comp.answersDay))), 'c-once'),
                          (Icons.bolt, l.compHowTieTitle, l.compHowTieSub, 'c-ties'),
                          (Icons.badge_outlined, l.compHowCardTitle, l.compHowCardSub, 'c-card'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _spot(
                        'c-invite',
                        radius: 14,
                        CompGoldButton(label: l.compInviteToPlay, onPressed: () => shareCompInvite(context, ref, comp)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.compInviteToPlaySub,
                        textAlign: TextAlign.center,
                        style: HazriText.caption.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!noor.running) return screen;
    // NR7: look only. The page ignores taps; Noor's own controls answer.
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(child: screen),
        const NoorOverlay(tour: NoorTour.competition),
      ],
    );
  }
}

/// The prizes as a podium, 2-1-3. The admin's prize text gives each place a
/// line ("1st line" for first, and so on); with fewer than three lines the
/// podium carries no words and the text stands under it.
class _PrizesCard extends StatelessWidget {
  const _PrizesCard({required this.comp, required this.language});

  final Competition comp;
  final String language;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final text = comp.prizes.of(language).trim();
    final lines = [
      for (final s in text.split('\n'))
        if (s.trim().isNotEmpty) s.trim(),
    ];
    final perPlace = lines.length >= 3;

    Widget col(int place, double h, List<Color> bg, Color ink) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (perPlace)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                lines[place - 1],
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: HazriText.caption.copyWith(color: c.ink2, fontSize: 12, height: 1.25),
              ),
            ),
          const SizedBox(height: 6),
          Container(
            height: h,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bg),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Text('$place', style: HazriText.display22.copyWith(color: ink, fontSize: 20)),
          ),
        ],
      ),
    );

    return HazriCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: CompColors.goldDeep, size: 20),
              const SizedBox(width: 6),
              Text(l.compPrizes, style: HazriText.sectionTitle.copyWith(color: c.ink)),
            ],
          ),
          if (!perPlace && text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(text, style: HazriText.bodySmall.copyWith(color: c.ink2)),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              col(2, 48, const [Color(0xFFE4E7EE), Color(0xFFC9CDD8)], const Color(0xFF4D5070)),
              const SizedBox(width: 8),
              col(1, 70, const [Color(0xFFF8D58A), CompColors.goldDeep], CompColors.goldInk),
              const SizedBox(width: 8),
              col(3, 36, const [Color(0xFFEBC29B), CompColors.bronze], const Color(0xFF5A3214)),
            ],
          ),
        ],
      ),
    );
  }
}

class _HowTiles extends StatelessWidget {
  const _HowTiles({required this.tiles, required this.spot});

  /// Icon, title, line, and the id Noor lights it by (22-noor §7).
  final List<(IconData, String, String, String?)> tiles;
  final Widget Function(String id, Widget child, {double radius}) spot;

  Widget _lit(String? id, Widget child) => id == null ? child : spot(id, child);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tile((IconData, String, String, String?) t) => Expanded(
      child: _lit(t.$4, HazriCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(t.$1, size: 20, color: c.kesri),
            const SizedBox(height: 4),
            Text(t.$2, style: HazriText.bodyStrong.copyWith(color: c.ink, fontSize: 15)),
            const SizedBox(height: 2),
            Text(t.$3, style: HazriText.caption.copyWith(color: c.ink2, fontSize: 12, height: 1.3)),
          ],
        ),
      )),
    );
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(tiles[i]),
                const SizedBox(width: 8),
                if (i + 1 < tiles.length) tile(tiles[i + 1]) else const Spacer(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One round on the timeline: done in green with its points and time,
/// today's open round in saffron with Play now and the hours left, the
/// rest by date.
class _RoundStep extends StatelessWidget {
  const _RoundStep({required this.round, required this.view, required this.language, required this.last, required this.now});

  final CompRound round;
  final CompView view;
  final String language;
  final bool last;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final dates = HazriDates.of(context);
    final mine = view.me?.rounds[round.n];
    final played = mine?.done == true;
    final today = round.day == view.today;
    final past = round.day.compareTo(view.today) < 0;
    final open = today && !played && view.phase == CompPhase.live;
    final left = istDayStart(addIstDays(round.day, 1)).difference(now.toUtc());
    final hoursLeft = left.isNegative ? 0 : (left.inMinutes / 60).ceil();

    final Widget dot = Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: played ? c.sage : (open ? c.kesri : c.card2),
        boxShadow: open ? [BoxShadow(color: c.kesriSoft, spreadRadius: 4)] : null,
      ),
      child: played
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : Text('${round.n}', style: HazriText.captionStrong.copyWith(color: open ? Colors.white : c.muted)),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                dot,
                if (!last) Expanded(child: Container(width: 2, color: c.rule)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dates.shortDate(dateOfDay(round.day)), style: HazriText.caption.copyWith(color: c.muted, fontSize: 11.5)),
                  Text(
                    round.title.of(language),
                    style: HazriText.bodyStrong.copyWith(color: past || played || open ? c.ink : c.ink2, fontSize: 14.5),
                  ),
                  if (played)
                    Text(
                      l.compRoundScore(mine!.points, formatCompTime(mine.timeMs)),
                      style: HazriText.captionStrong.copyWith(color: c.sage, fontSize: 12),
                    )
                  else if (open)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: FilledButton(
                        onPressed: () => context.push(Routes.compPlay(round.n)),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.kesri,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(l.compPlayNowLeft(hoursLeft)),
                      ),
                    )
                  else if (past)
                    Text(l.compRoundMissed, style: HazriText.caption.copyWith(color: c.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WinnerCard extends StatelessWidget {
  const _WinnerCard({
    required this.comp,
    required this.place,
    required this.language,
    required this.profile,
  });

  final Competition comp;
  final int place;
  final String language;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final text = comp.prizes.of(language).trim();
    final lines = [
      for (final s in text.split('\n'))
        if (s.trim().isNotEmpty) s.trim(),
    ];
    final prize = lines.length >= 3
        ? lines[place - 1]
        : (text.isEmpty ? null : text);
    final email = profile.email?.trim();
    final phone = profile.phone?.trim();
    final ways = [
      if (email != null && email.isNotEmpty) maskEmail(email),
      if (phone != null && phone.isNotEmpty) maskPhone(phone),
    ];
    final (light, dark, ink) = switch (place) {
      1 => (
        const Color(0xFFF8D58A),
        const Color(0xFFD99A2B),
        const Color(0xFF3A1A06),
      ),
      2 => (
        const Color(0xFFE9ECF2),
        const Color(0xFFA9B0BE),
        const Color(0xFF2A2F3E),
      ),
      _ => (
        const Color(0xFFF1C7A0),
        const Color(0xFFB8763F),
        const Color(0xFF3A1A06),
      ),
    };
    return Container(
      key: const ValueKey('comp-winner-card'),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF6E0), Color(0xFFFBE7BD)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CompColors.goldDeep, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.4),
                    colors: [light, dark],
                  ),
                ),
                child: Text(
                  '$place',
                  style: HazriText.bodyStrong.copyWith(
                    color: ink,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      switch (place) {
                        1 => l.compYouWon1,
                        2 => l.compYouWon2,
                        _ => l.compYouWon3,
                      }.toUpperCase(),
                      style: HazriText.eyebrow.copyWith(
                        color: CompColors.goldDeep,
                        fontSize: 11,
                      ),
                    ),
                    if (prize != null)
                      Text(
                        prize,
                        style: HazriText.display22.copyWith(
                          color: CompColors.goldInk,
                          fontSize: 19,
                          height: 1.15,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            ways.isEmpty
                ? l.compWinnerNoContact
                : l.compWinnerContact(ways.join(' · ')),
            style: HazriText.bodySmall.copyWith(
              color: const Color(0xFF4A3A2A),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: CompGoldButton(
                  label: l.compYourCertificate,
                  onPressed: () => context.push(Routes.compCertificate),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push(Routes.profileEdit),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CompColors.goldInk,
                    side: const BorderSide(
                      color: CompColors.goldDeep,
                      width: 1.5,
                    ),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    ways.isEmpty ? l.compAddContact : l.compCheckDetails,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// h•••@gmail.com
String maskEmail(String e) {
  final at = e.indexOf('@');
  if (at <= 0) return e;
  return '${e[0]}•••${e.substring(at)}';
}

/// +91 98•••• 4521: the first and last digits stay.
String maskPhone(String p) {
  final digits = p.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.length < 7) return p;
  return '${digits.substring(0, digits.length - 8 > 0 ? digits.length - 8 : 2)}•••• ${digits.substring(digits.length - 4)}';
}
