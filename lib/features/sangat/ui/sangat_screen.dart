import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/menu_sheet.dart';
import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../core/widgets/tab_header.dart';
import '../../profile/data/profile_controller.dart';
import '../../profile/ui/messages.dart';
import '../../badges/data/badge_controller.dart';
import '../data/sangat_api.dart';
import '../data/sangat_controller.dart';
import '../../live/data/live_controller.dart';
import '../../live/domain/live_group.dart';
import '../../live/ui/live_cards.dart';
import '../domain/sangat_models.dart';
import 'sangat_widgets.dart';
import '../../audio/data/audio_controller.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/time/clock.dart';
import '../../live/ui/live_screen.dart';
import '../../noor/data/noor_controller.dart';
import '../../noor/domain/noor_tour.dart';
import '../../noor/ui/noor_bubble.dart';
import '../../noor/ui/noor_spot.dart';
import '../../noor/ui/noor_stages.dart';
import '../../simran/data/simran_controller.dart';

/// The Sangat tab (08-sangat §8.1 as changed by 15-live-sangat LS2-LS4a,
/// designs 125 and 126): two tabs, Discover and My groups. The copy on the
/// phone shows first (§5.2).
class SangatScreen extends ConsumerStatefulWidget {
  const SangatScreen({super.key});

  @override
  ConsumerState<SangatScreen> createState() => _SangatScreenState();
}

class _SangatScreenState extends ConsumerState<SangatScreen> with WidgetsBindingObserver {
  final _busy = <String>{};
  bool _visible = false;

  /// The tab chosen by a tap; null until then, so the default of LS2 holds.
  int? _tab;

  /// 22-noor: the tab the person was on when Noor began (NR8), the
  /// built-in groups' heading to scroll to, and the wait before NR1.
  int? _tabBefore;
  final _builtInKey = GlobalKey();
  final _scroll = ScrollController();
  Timer? _noorWait;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // NR2 reads whether anything is playing; held open so the answer is
    // there when the tab opens.
    ref.listenManual(playbackStateProvider, (_, _) {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _noorWait?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps the tab built when another is showing, with tickers
    // off; refresh each time it comes into view, not only the first time,
    // or a paath read on another tab never shows here.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    // LS2: the default is chosen afresh each time the tab opens.
    if (visible) _tab = null;
    if (visible) WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    if (visible) {
      _noorSoon();
    } else {
      _noorWait?.cancel();
      // NR11: another tab ends the tour.
      if (ref.read(noorTourProvider).running) unawaited(ref.read(noorTourProvider.notifier).close());
    }
  }

  /// NR1: a moment after the tab opens, so a sheet about to show goes first.
  void _noorSoon() {
    _noorWait?.cancel();
    _noorWait = Timer(const Duration(milliseconds: 1200), () {
      final noor = ref.read(noorTourProvider.notifier);
      if (!noor.seen && _calm()) unawaited(_startNoor());
    });
  }

  /// NR2: the tab in view with nothing over it, nothing playing or sitting,
  /// no badge waiting.
  bool _calm() {
    if (!mounted || !_visible) return false;
    if (!ref.read(settingsProvider).onboardingDone) return false;
    if (ref.read(playbackStateProvider).value?.playing ?? false) return false;
    if (ref.read(liveListenerProvider) != null) return false;
    if (ref.read(simranSessionProvider).active) return false;
    if (ref.read(pendingBadgeProvider) != null) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    return !(rootNavigatorKey.currentState?.canPop() ?? false);
  }

  Future<void> _startNoor() async {
    if (ref.read(noorTourProvider).running) return;
    setState(() => _tabBefore = _tab);
    await ref.read(noorTourProvider.notifier).start();
  }

  /// Each part opens at the top of its screen; the built-in groups' part
  /// scrolls to them. When the tour ends, NR8.
  void _onNoor(NoorTourState? was, NoorTourState now) {
    if (was?.index == now.index) return;
    if (!now.running) {
      setState(() {
        _tab = _tabBefore;
        _tabBefore = null;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final spot = _builtInKey.currentContext;
      if (now.step?.stage == NoorStage.builtIn && spot != null) {
        unawaited(Scrollable.ensureVisible(spot, duration: const Duration(milliseconds: 400), alignment: 0.05));
      } else if (_scroll.hasClients) {
        _scroll.jumpTo(0);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _visible) unawaited(_refresh());
    // NR11: Noor pauses when the app goes to the background.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      unawaited(ref.read(noorTourProvider.notifier).pause());
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    // 12-badges SF4: the Sangat facts when the tab opens.
    unawaited(ref.read(badgeControllerProvider).refreshFacts());
    // What waited in the outbox goes first, so the totals that come back
    // already hold it.
    unawaited(ref.read(liveStatusProvider.notifier).refresh());
    await ref.read(outboxSenderProvider).send();
    if (!mounted) return;
    await ref.read(sangatListsProvider.notifier).refresh();
  }

  Future<void> _toggle(SangatGroup g) async {
    final l = L.of(context);
    final api = ref.read(sangatApiProvider);
    setState(() => _busy.add(g.groupId));
    try {
      // Leave is inside the group (design 3E, 2026-10-29); this row only joins.
      if (g.isMember) return;
      await api.joinBuiltIn(g.groupId);
      await ref.read(sangatListsProvider.notifier).setMember(true);
      await _refresh();
    } on Object catch (e) {
      if (mounted) ProfileMessages.snack(context, ProfileMessages.of(l, e));
    } finally {
      if (mounted) setState(() => _busy.remove(g.groupId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final view = ref.watch(sangatListsProvider);
    final lists = view?.value;
    final mine = lists?.mine ?? const <SangatGroup>[];
    final builtIn = lists?.builtIn ?? const <SangatGroup>[];
    final live = ref.watch(liveStatusProvider);
    // The server's list of mine holds the built-in groups you joined; the
    // built-in list is read as well, in case one answer is newer.
    final mineIds = {for (final g in mine) g.groupId};
    final joinedBuiltIn = [for (final g in builtIn) if (g.isMember && !mineIds.contains(g.groupId)) g];
    // LS2: "My groups · N" counts every group you are in: live, built-in and
    // your own.
    final count = mine.length + joinedBuiltIn.length + live.joinedCount;
    // LS2: My groups when you are in any group, else Discover; chosen once
    // each time the tab opens (when there is something to choose from), so
    // joining a group does not move you off the tab you are on.
    if (view != null) _tab ??= count > 0 ? 1 : 0;
    // 22-noor: while Noor plays, the part chooses the tab (§1).
    ref.listen(noorTourProvider, _onNoor);
    final noor = ref.watch(noorTourProvider);
    final stage = noor.step?.stage;
    final tab = switch (stage) {
      null => _tab ?? 0,
      NoorStage.discover || NoorStage.builtIn || NoorStage.live => 0,
      NoorStage.mine || NoorStage.invite || NoorStage.group => 1,
    };
    final tourGroup = noor.running ? noorTourGroup(l, ref.read(clockProvider).now(), mine) : null;

    final screen = Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: PhoneWidth(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              controller: _scroll,
              // Room under the last card for Noor (22-noor, design 149).
              padding: EdgeInsets.fromLTRB(HazriSize.gutter, 0, HazriSize.gutter, noor.running ? 200 : 24),
              children: [
                TabHeader(
                  title: l.sangatTitle,
                  onMenu: () => showMenuDrawer(context),
                  titleTrailing: noor.running ? null : _NoorAsk(onTap: _startNoor),
                ),
                NoorSpot(
                  ids: const {'tabs'},
                  radius: 14,
                  child: _Tabs(
                    index: tab,
                    labels: [l.sangatTabDiscover, l.sangatTabMine(count)],
                    onTap: (i) => setState(() => _tab = i),
                  ),
                ),
                const SizedBox(height: 10),
                UpdatedLine(savedAt: view?.savedAt, offline: view?.offline ?? false),
                if (view == null || (view.offline && lists == null))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: view == null
                        ? const Center(
                            child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
                          )
                        : HazriCard(
                            child: Text(l.sangatOffline, style: HazriText.body.copyWith(color: c.ink2)),
                          ),
                  ),
                if (tab == 0) ..._discover(context, builtIn, live) else ..._mine(context, mine, joinedBuiltIn, live, tourGroup),
              ],
            ),
          ),
        ),
      ),
    );
    if (!noor.running) return screen;
    // NR7: look only. Every screen of the tour ignores taps; Noor's own
    // controls are the only thing that answers.
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              screen,
              // NR6: the live page, silent.
              if (stage == NoorStage.live) LiveScreen(groupId: liveGroups.first.id, preview: true),
              if (stage == NoorStage.invite && tourGroup != null) NoorInviteStage(group: tourGroup),
              if (stage == NoorStage.group && tourGroup != null) NoorGroupStage(group: tourGroup),
            ],
          ),
        ),
        NoorOverlay(lift: stage == NoorStage.invite ? 294 : 0),
      ],
    );
  }

  /// LS3, design 125: the live groups as tall cards, the built-in groups,
  /// then your own group.
  List<Widget> _discover(BuildContext context, List<SangatGroup> builtIn, LiveView live) {
    final c = context.colors;
    final l = L.of(context);
    final hasProfile = ref.watch(profileControllerProvider) is ProfileLoaded;
    return [
      SizedBox(
        height: 236,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < liveGroups.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: NoorSpot(
                  ids: {'l${i + 1}'},
                  child: LiveCard(
                    def: liveGroups[i],
                    status: live.of(liveGroups[i].id),
                    waiting: live.offline && live.groups.isEmpty,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Eyebrow(l.sangatBuiltInGroups, colour: c.ink2, key: _builtInKey),
      ),
      const SizedBox(height: 8),
      if (builtIn.isNotEmpty)
        NoorSpot(
          ids: const {'join'},
          child: HazriCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < builtIn.length; i++)
                  NoorSpot(
                    ids: {'b${i + 1}'},
                    child: BuiltInGroupRow(
                      group: builtIn[i],
                      divider: i > 0,
                      busy: _busy.contains(builtIn[i].groupId),
                      onToggle: () => _toggle(builtIn[i]),
                      onTap: builtIn[i].isMember ? () => context.push(Routes.sangatGroup(builtIn[i].groupId)) : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 16),
      HazriCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.sangatOwnGroup, style: HazriText.bodyStrong.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(l.sangatOwnGroupSub, style: HazriText.bodySmall.copyWith(color: c.ink2)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: l.sangatCreate,
                    onPressed: () => hasProfile ? context.push(Routes.sangatCreate) : _needsProfile(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PrimaryButton(
                    label: l.sangatJoinGroupTile,
                    secondary: true,
                    onPressed: () => context.push(Routes.sangatJoin()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  /// LS4a, design 126: Create and Join at the top, the live groups you are
  /// in, then running and ended.
  List<Widget> _mine(
    BuildContext context,
    List<SangatGroup> mine,
    List<SangatGroup> joinedBuiltIn,
    LiveView live,
    SangatGroup? tourGroup,
  ) {
    final c = context.colors;
    final l = L.of(context);
    final hasProfile = ref.watch(profileControllerProvider) is ProfileLoaded;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final seconds = ref.watch(liveSecondsProvider).value ?? const {};
    final liveIn = [for (final d in liveGroups) if (live.of(d.id).joined) d];
    final running = [...mine.where((g) => !groupEnded(g)), ...joinedBuiltIn];
    final ended = mine.where(groupEnded).toList();
    // NR5: while Noor plays, the example group leads the running ones.
    final example = tourGroup != null && tourGroup.groupId == noorExampleId ? tourGroup : null;
    if (example != null) running.insert(0, example);
    Widget tile(SangatGroup g) {
      final t = g == example
          ? NoorExampleTile(group: g)
          : GroupGridTile(group: g, onTap: () => context.push(Routes.sangatGroup(g.groupId)));
      return g.groupId == tourGroup?.groupId ? NoorSpot(ids: const {'ex'}, child: t) : t;
    }

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Eyebrow(text, colour: c.ink2),
        );
    return [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: NoorSpot(
                ids: const {'create'},
                child: SangatActionTile(
                icon: HazriIconData.plus,
                label: l.sangatCreate,
                sub: l.sangatCreateSub,
                background: dark ? c.card2 : c.primary,
                foreground: Colors.white,
                onTap: () => hasProfile ? context.push(Routes.sangatCreate) : _needsProfile(context),
              ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SangatActionTile(
                icon: HazriIconData.code,
                label: l.sangatJoinGroupTile,
                sub: l.sangatJoinGroupSub,
                background: c.kesriSoft,
                foreground: c.kesriInk,
                onTap: () => context.push(Routes.sangatJoin()),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (liveIn.isNotEmpty) ...[
        heading(l.liveYouAreIn),
        HazriCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final d in liveIn)
                LiveRow(
                  def: d,
                  status: live.of(d.id),
                  minutesToday: (seconds[d.id]?.today ?? 0) ~/ 60,
                  waiting: live.offline && live.groups.isEmpty,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
      if (running.isEmpty && ended.isEmpty && liveIn.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(l.sangatNoGroups, style: HazriText.bodySmall.copyWith(color: c.muted)),
        ),
      if (running.isNotEmpty) ...[
        heading(l.sangatRunningHeading),
        TwoColumnGrid(
          children: [
            for (final g in running) tile(g),
          ],
        ),
      ],
      if (ended.isNotEmpty) ...[
        heading(l.sangatEndedHeading),
        TwoColumnGrid(
          children: [
            for (final g in ended) GroupGridTile(group: g, onTap: () => context.push(Routes.sangatGroup(g.groupId))),
          ],
        ),
      ],
    ];
  }

  /// CG1: Create without a profile shows the profile prompt.
  void _needsProfile(BuildContext context) {
    final l = L.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.sangatCreateNeedsProfile, style: HazriText.body),
            const SizedBox(height: 16),
            PrimaryButton(
              label: l.profileBannerTitle,
              onPressed: () {
                Navigator.of(sheet).pop();
                context.push(Routes.profileSetup);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The two tabs, Discover first (LS2).
class _Tabs extends StatelessWidget {
  const _Tabs({required this.index, required this.labels, required this.onTap});

  final int index;
  final List<String> labels;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: i == index ? c.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HazriText.captionStrong.copyWith(color: i == index ? c.ink : c.ink2, fontSize: 14),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// NR3: the "?" beside the Sangat header, which plays Noor's tour again.
class _NoorAsk extends StatelessWidget {
  const _NoorAsk({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colour = dark ? c.kesri : c.primary;
    final label = L.of(context).noorAsk;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // A 26 dp mark in a 40 dp target.
          child: SizedBox.square(
            dimension: 40,
            child: Center(
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: colour, width: 2)),
                child: Text('?', style: HazriText.bodyStrong.copyWith(color: colour, fontSize: 15, height: 1)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
