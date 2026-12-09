import 'package:flutter/material.dart';
import '../database/app_database.dart';
import '../models/company_summary.dart';
import '../services/cached_company_repository.dart';
import '../services/company_repository.dart';
import '../services/device_activation_store.dart';
import '../services/http_company_repository.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/connection_error_dialog.dart';
import '../widgets/firm_card.dart';
import '../widgets/sticky_header_delegate.dart';
import 'landing_screen.dart';
import 'version_info_screen.dart';

/// First screen after Splash: lets the user pick which firm/company to work
/// with. Fetches the firm list from the fixed 'Company' database's CmpData
/// table (injectable CompanyRepository); the selected CompanySummary.code
/// becomes the database name for everything fetched from here on
/// (financial years, accounts, statements).
class FirmSelectionScreen extends StatefulWidget {
  final CompanyRepository? repository;

  const FirmSelectionScreen({super.key, this.repository});

  @override
  State<FirmSelectionScreen> createState() => _FirmSelectionScreenState();
}

class _FirmSelectionScreenState extends State<FirmSelectionScreen> {
  // Cached (stale-while-revalidate) over the PHP HTTP API. To revert to
  // an uncached fetch: pass HttpCompanyRepository() directly. To revert
  // the remote side to the direct socket connection: use
  // SqlServerCompanyRepository (lib/services/sql_server_company_repository.dart,
  // unchanged) as `remote`.
  late final CompanyRepository _repository =
      widget.repository ??
      CachedCompanyRepository(
        remote: HttpCompanyRepository(),
        database: AppDatabase.instance,
      );

  CachedCompanyRepository? get _cachedRepository {
    final repository = _repository;
    return repository is CachedCompanyRepository ? repository : null;
  }

  late Future<List<CompanySummary>> _initialLoad;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _initialLoad = _repository.fetchCompanies();
    // Fire-and-forget side watcher: shows the "No Internet Connection"
    // dialog on a cold-start failure, without disturbing the future that
    // the FutureBuilder below awaits for its own error rendering.
    _initialLoad.then(
      (_) {},
      onError: (Object error) {
        if (!mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) showConnectionErrorDialog(context, error);
        });
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    try {
      final cached = _cachedRepository;
      if (cached != null) {
        await cached.refreshNow();
      } else {
        final next = _repository.fetchCompanies();
        setState(() => _initialLoad = next);
        await next;
      }
    } catch (error) {
      if (mounted) await showConnectionErrorDialog(context, error);
    }
  }

  void _selectFirm(CompanySummary company) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => LandingScreen(
          companyCode: company.code,
          companyName: company.name,
          companyPanNo: company.panNo ?? '',
          companyGstNo: company.gstNo ?? '',
          companyStation: company.station ?? '',
        ),
      ),
    );
  }

  List<CompanySummary> _filtered(List<CompanySummary> companies) {
    if (_query.isEmpty) return companies;
    final q = _query.toLowerCase();
    return companies
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) || c.id.toString().contains(q),
        )
        .toList();
  }

  Widget _buildFirmsSliver(double hPad, List<CompanySummary> companies) {
    final filtered = _filtered(companies);

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'No matching firms',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 16),
      sliver: SliverList.separated(
        itemCount: filtered.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final company = filtered[index];
          return FirmCard(
            name: company.name,
            gstNo: company.gstNo,
            station: company.station,
            onTap: () => _selectFirm(company),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final hPad = responsiveHorizontalPadding(constraints.maxWidth);
              return RefreshIndicator(
                onRefresh: _onRefresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 24, hPad, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (context) => const VersionInfoScreen()),
                              ),
                              child: Container(
                                width: 88,
                                height: 88,
                                decoration: const BoxDecoration(
                                  color: AppColors.brandRed,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  'M',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 40,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'MultiPro Software',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              DeviceActivationStore.instance.contactName != null
                                  ? 'Hi, ${DeviceActivationStore.instance.contactName}'
                                  : 'Welcome back',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Select an organization to manage your accounts.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: StickyHeaderDelegate(
                        height: 72,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 12),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _query = value),
                              decoration: InputDecoration(
                                hintText: 'Search organization...',
                                hintStyle: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: Colors.grey.shade500,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 10)),
                    FutureBuilder<List<CompanySummary>>(
                      future: _initialLoad,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          );
                        }
                        if (snapshot.hasError) {
                          return SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Text(
                                  'Could not load firms.\n${snapshot.error}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.black54),
                                ),
                              ),
                            ),
                          );
                        }

                        final cached = _cachedRepository;
                        if (cached == null) {
                          return _buildFirmsSliver(
                            hPad,
                            snapshot.data ?? const [],
                          );
                        }

                        return StreamBuilder<List<CompanySummary>>(
                          stream: cached.watchCompanies(),
                          initialData: snapshot.data,
                          builder: (context, streamSnapshot) {
                            return _buildFirmsSliver(
                              hPad,
                              streamSnapshot.data ?? const [],
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
