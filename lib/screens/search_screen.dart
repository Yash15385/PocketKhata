import 'package:material_ui/material_ui.dart';

import '../state/ledger_controller.dart';
import '../theme/ledger_painters.dart';
import '../theme/ledger_theme.dart';
import '../widgets/entry_editor_sheet.dart';
import '../widgets/ledger_line_tile.dart';

/// Real-time ledger search & one-tap offline CSV export screen.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _exporting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _exportCsv() async {
    if (_exporting) return;
    final controller = LedgerScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      final file = await controller.exportAllToCsv();
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Saved offline CSV: ${file.path}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = LedgerScope.of(context);
    final palette = LedgerTheme.paletteOf(context);
    final results = controller.searchResults;

    return Scaffold(
      backgroundColor: palette.paper,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Search & Export',
                      style: LedgerTheme.handwritten(
                        color: palette.khataRed,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    key: const Key('export_csv_btn'),
                    onPressed: _exporting ? null : _exportCsv,
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: Text(
                      _exporting ? 'Exporting...' : 'Export to CSV',
                      style: LedgerTheme.typewriter(
                        color: const Color(0xFFFAF6EE),
                        fontSize: 11.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.khataRed,
                      foregroundColor: const Color(0xFFFAF6EE),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search Slip Input
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: TextField(
                key: const Key('search_field'),
                controller: _searchController,
                onChanged: controller.updateSearchQuery,
                style: LedgerTheme.inkBody(color: palette.ink, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Search notes, ₹ amount, UPI/Cash/Card, or date...',
                  hintStyle: LedgerTheme.inkBody(
                    color: palette.mutedInk.withValues(alpha: 0.75),
                    fontSize: 13.5,
                  ),
                  prefixIcon: Icon(Icons.search_rounded, color: palette.khataRed),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            controller.updateSearchQuery('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: palette.paperAlt,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.ruledLine),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.khataRed, width: 1.5),
                  ),
                ),
              ),
            ),

            // Ruled Results List
            Expanded(
              child: CustomPaint(
                painter: RuledPaperPainter(
                  palette: palette,
                  lineSpacing: 60.0,
                  marginX: 48.0,
                ),
                child: results.isEmpty
                    ? Center(
                        child: Text(
                          'No matching entries found.',
                          style: LedgerTheme.handwritten(
                            color: palette.mutedInk,
                            fontSize: 21,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 20),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final entry = results[index];
                          return LedgerLineTile(
                            entry: entry,
                            lineHeight: 60.0,
                            showDateSubtitle: true,
                            onTap: () => EntryEditorSheet.show(
                              context,
                              existingEntry: entry,
                              initialDate: entry.date,
                            ),
                            onDismissed: () => controller.deleteEntry(entry),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
