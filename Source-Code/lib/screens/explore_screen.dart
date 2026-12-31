import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../providers/hackmatch_store.dart';
import '../routes/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/hackathon_card.dart';
import 'add_hackathon_sheet.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _selectedMode;
  String? _selectedStatus;
  String? _selectedTrack;
  bool _bookmarkedOnly = false;

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _selectedMode != null ||
      _selectedStatus != null ||
      _selectedTrack != null ||
      _bookmarkedOnly;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _selectedMode = null;
      _selectedStatus = null;
      _selectedTrack = null;
      _bookmarkedOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = HackMatchScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tracks = store.availableTracks;
    final filtered = store.filterHackathons(
      query: _query,
      mode: _selectedMode,
      status: _selectedStatus,
      track: _selectedTrack,
      bookmarkedOnly: _bookmarkedOnly,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Hackathons'),
        actions: [
          if (_hasActiveFilters)
            TextButton(
              onPressed: _clearFilters,
              child: const Text('Clear'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'explore_add_event_fab',
        onPressed: () => AddHackathonSheet.show(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Event'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Search title, organizer, or track...',
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(
                colors.surfaceContainerHighest.withValues(alpha: 0.55),
              ),
              leading: const Icon(Icons.search),
              trailing: [
                if (_query.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close),
                  ),
              ],
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  avatar: Icon(
                    _bookmarkedOnly ? Icons.bookmark : Icons.bookmark_border,
                    size: 16,
                  ),
                  label: const Text('Saved'),
                  selected: _bookmarkedOnly,
                  onSelected: (selected) => setState(() => _bookmarkedOnly = selected),
                ),
                const SizedBox(width: 8),
                for (final mode in AppConstants.hackathonModes) ...[
                  FilterChip(
                    label: Text(Formatters.modeLabel(mode)),
                    selected: _selectedMode == mode,
                    onSelected: (selected) =>
                        setState(() => _selectedMode = selected ? mode : null),
                  ),
                  const SizedBox(width: 8),
                ],
                for (final status in const ['registered', 'interested', 'submitted']) ...[
                  FilterChip(
                    label: Text(Formatters.registrationLabel(status)),
                    selected: _selectedStatus == status,
                    onSelected: (selected) =>
                        setState(() => _selectedStatus = selected ? status : null),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (tracks.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final track in tracks) ...[
                    ChoiceChip(
                      label: Text(track),
                      selected: _selectedTrack == track,
                      visualDensity: VisualDensity.compact,
                      onSelected: (selected) =>
                          setState(() => _selectedTrack = selected ? track : null),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Text(
                  '${filtered.length} ${filtered.length == 1 ? 'event' : 'events'} found',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'Offline SQLite',
                  style: textTheme.labelSmall?.copyWith(color: colors.secondary),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_outlined,
                    title: 'No matching hackathons',
                    message: _hasActiveFilters
                        ? 'Try removing a filter or searching with another keyword.'
                        : 'Add your first student hackathon event to get started.',
                    actionLabel: _hasActiveFilters ? 'Clear filters' : 'Add Event',
                    onAction: _hasActiveFilters
                        ? _clearFilters
                        : () => AddHackathonSheet.show(context),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final hackathon = filtered[index];
                      return HackathonCard(
                        hackathon: hackathon,
                        onTap: () => AppRoutes.openHackathonDetail(context, hackathon.id),
                        onToggleBookmark: () => store.toggleHackathonBookmark(hackathon.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
