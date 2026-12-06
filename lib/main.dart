import 'package:material_ui/material_ui.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:printing/printing.dart';

import 'models/customer.dart';
import 'services/database_service.dart';
import 'services/report_service.dart';

const Color _ink = Color(0xFF1B2450);
const Color _purple = Color(0xFF6558E8);
const Color _pink = Color(0xFFFF6FAE);
const Color _cyan = Color(0xFF35BDE7);
const Color _green = Color(0xFF26B98A);
const Color _orange = Color(0xFFFFA64D);
const Color _canvas = Color(0xFFF5F6FC);

final NumberFormat _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);
final DateFormat _dateFormat = DateFormat('dd MMM yyyy', 'id_ID');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  Intl.defaultLocale = 'id_ID';
  runApp(const DataBisaApp());
}

class DataBisaApp extends StatelessWidget {
  const DataBisaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Data Bisa',
      debugShowCheckedModeBanner: false,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: _purple, brightness: Brightness.light),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: _canvas,
          foregroundColor: _ink,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE6E8F2))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _purple, width: 1.5)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  bool _loading = true;
  List<Customer> _customers = [];

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    try {
      final data = await DatabaseService.instance.getAll();
      if (!mounted) return;
      setState(() {
        _customers = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat database: $error')),
      );
    }
  }

  Future<void> _addCustomer() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CustomerFormPage()),
    );
    if (saved == true) await _loadCustomers();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        customers: _customers,
        loading: _loading,
        onRefresh: _loadCustomers,
        onAddCustomer: _addCustomer,
        onOpenDatabase: () => setState(() => _selectedIndex = 1),
      ),
      DatabasePage(customers: _customers, onRefresh: _loadCustomers),
      ReportsPage(customers: _customers, onRefresh: _loadCustomers),
      const SettingsPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(key: ValueKey(_selectedIndex), child: pages[_selectedIndex]),
        ),
      ),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _addCustomer,
              backgroundColor: _purple,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Tambah konsumen', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) => setState(() => _selectedIndex = value),
        backgroundColor: Colors.white,
        indicatorColor: _purple.withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard_rounded), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.groups_2_outlined), selectedIcon: Icon(Icons.groups_2_rounded), label: 'Database'),
          NavigationDestination(icon: Icon(Icons.insert_chart_outlined_rounded), selectedIcon: Icon(Icons.insert_chart_rounded), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.tune_rounded), selectedIcon: Icon(Icons.tune_rounded), label: 'Info'),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.customers,
    required this.loading,
    required this.onRefresh,
    required this.onAddCustomer,
    required this.onOpenDatabase,
  });

  final List<Customer> customers;
  final bool loading;
  final Future<void> Function() onRefresh;
  final VoidCallback onAddCustomer;
  final VoidCallback onOpenDatabase;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = customers.where((c) => _sameDay(c.submissionDate, now)).toList();
    final month = customers.where((c) => c.submissionDate.year == now.year && c.submissionDate.month == now.month).toList();
    final todayLimit = today.fold<int>(0, (sum, c) => sum + c.limitAmount);
    final monthLimit = month.fold<int>(0, (sum, c) => sum + c.limitAmount);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _DashboardHeader(onAdd: onAddCustomer),
                const SizedBox(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Ringkasan hari ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
                  Text(DateFormat('EEEE, d MMM', 'id_ID').format(now), style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 12),
                if (loading)
                  const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                else ...[
                  Row(children: [
                    Expanded(child: _MetricCard(label: 'Pengajuan hari ini', value: today.length, icon: Icons.assignment_turned_in_rounded, color: _purple, suffix: 'konsumen')),
                    const SizedBox(width: 12),
                    Expanded(child: _MoneyMetricCard(label: 'Total limit hari ini', value: todayLimit, icon: Icons.account_balance_wallet_rounded, color: _green)),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _MetricCard(label: 'Pengajuan bulan ini', value: month.length, icon: Icons.calendar_month_rounded, color: _pink, suffix: 'konsumen')),
                    const SizedBox(width: 12),
                    Expanded(child: _MoneyMetricCard(label: 'Total limit bulan ini', value: monthLimit, icon: Icons.trending_up_rounded, color: _orange)),
                  ]),
                  const SizedBox(height: 22),
                  _SectionHeading(title: 'Aktivitas 7 hari terakhir', actionText: 'Lihat database', onAction: onOpenDatabase),
                  const SizedBox(height: 12),
                  _WeeklyActivityCard(customers: customers),
                  const SizedBox(height: 22),
                  const _SectionHeading(title: 'Ringkasan VAS'),
                  const SizedBox(height: 12),
                  _VasSummaryCard(customers: month),
                  const SizedBox(height: 22),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Pengajuan terbaru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
                    TextButton(onPressed: onOpenDatabase, child: const Text('Lihat semua')),
                  ]),
                  const SizedBox(height: 8),
                  if (customers.isEmpty)
                    const _EmptyCard(
                      icon: Icons.person_search_rounded,
                      title: 'Belum ada data konsumen',
                      subtitle: 'Tambahkan pengajuan pertama untuk mulai membuat laporan.',
                    )
                  else
                    ...customers.take(3).map((c) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CustomerListCard(customer: c, onTap: () => _openCustomerDetails(context, c, onRefresh)),
                        )),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5449D8), Color(0xFF8469ED), Color(0xFFEF78B5)],
        ),
        boxShadow: [BoxShadow(color: _purple.withValues(alpha: 0.24), blurRadius: 24, offset: const Offset(0, 12))],
      ),
      child: Stack(children: [
        Positioned(right: -15, top: -25, child: Icon(Icons.auto_awesome_rounded, size: 110, color: Colors.white.withValues(alpha: 0.09))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 10),
            const Text('DATA BISA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1.4)),
            const Spacer(),
            const Icon(Icons.waving_hand_rounded, color: Color(0xFFFFD98A), size: 21),
          ]),
          const SizedBox(height: 24),
          const Text('Halo, semangat produktif!', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('Catat pengajuan, pantau pencapaian, dan kelola data konsumen dalam satu tempat.', style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12, height: 1.45)),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _purple, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13)),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Input konsumen baru', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon, required this.color, required this.suffix});
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String suffix;

  @override
  Widget build(BuildContext context) => _BaseMetricCard(
        label: label,
        icon: icon,
        color: color,
        valueWidget: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.toDouble()),
          duration: const Duration(milliseconds: 850),
          curve: Curves.easeOutCubic,
          builder: (_, animated, __) => Text(animated.round().toString(), style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: _ink)),
        ),
        suffix: suffix,
      );
}

class _MoneyMetricCard extends StatelessWidget {
  const _MoneyMetricCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => _BaseMetricCard(
        label: label,
        icon: icon,
        color: color,
        valueWidget: Text(_compactMoney(value), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: _ink), maxLines: 1, overflow: TextOverflow.ellipsis),
        suffix: 'akumulasi limit',
      );
}

class _BaseMetricCard extends StatelessWidget {
  const _BaseMetricCard({required this.label, required this.icon, required this.color, required this.valueWidget, required this.suffix});
  final String label;
  final IconData icon;
  final Color color;
  final Widget valueWidget;
  final String suffix;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 142),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.035), blurRadius: 15, offset: const Offset(0, 5))]),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 19)),
          valueWidget,
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: _ink, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(suffix, style: const TextStyle(fontSize: 9, color: Colors.black45)),
        ]),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.actionText, this.onAction});
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink))),
        if (actionText != null) TextButton(onPressed: onAction, child: Text(actionText!)),
      ]);
}

class _WeeklyActivityCard extends StatelessWidget {
  const _WeeklyActivityCard({required this.customers});
  final List<Customer> customers;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(7, (index) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - index));
      return (day, customers.where((c) => _sameDay(c.submissionDate, day)).length);
    });
    final maxCount = days.fold<int>(1, (max, item) => item.$2 > max ? item.$2 : max);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Jumlah pengajuan', style: TextStyle(fontWeight: FontWeight.w700, color: _ink, fontSize: 12)),
          Text('${customers.length} total data', style: const TextStyle(color: Colors.black45, fontSize: 10)),
        ]),
        const SizedBox(height: 18),
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: days.map((item) {
              final ratio = item.$2 / maxCount;
              final color = _sameDay(item.$1, now) ? _pink : _purple;
              return Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text('${item.$2}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _ink)),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: ratio),
                    duration: const Duration(milliseconds: 750),
                    curve: Curves.easeOutBack,
                    builder: (_, height, __) => Container(
                      height: 66 * height + 5,
                      width: 19,
                      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.7), color]), borderRadius: BorderRadius.circular(9)),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(DateFormat('EE', 'id_ID').format(item.$1), style: const TextStyle(fontSize: 9, color: Colors.black54, fontWeight: FontWeight.w600)),
                ]),
              ));
            }).toList(),
          ),
        ),
      ]),
    );
  }
}

class _VasSummaryCard extends StatelessWidget {
  const _VasSummaryCard({required this.customers});
  final List<Customer> customers;

  @override
  Widget build(BuildContext context) {
    const options = [
      ('Aman+', _purple, Icons.shield_rounded),
      ('Santai 12', _cyan, Icons.spa_rounded),
      ('Santai 24', _orange, Icons.calendar_view_month_rounded),
      ('TECPRO', _pink, Icons.phonelink_lock_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      child: GridView.builder(
        itemCount: options.length,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.7),
        itemBuilder: (_, index) {
          final item = options[index];
          final count = customers.where((c) => c.vas.contains(item.$1)).length;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(color: item.$2.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(15)),
            child: Row(children: [
              Icon(item.$3, color: item.$2, size: 19),
              const SizedBox(width: 7),
              Expanded(child: Text(item.$1, style: const TextStyle(fontSize: 10, color: _ink, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
              Text('$count', style: TextStyle(color: item.$2, fontSize: 16, fontWeight: FontWeight.w900)),
            ]),
          );
        },
      ),
    );
  }
}

class DatabasePage extends StatefulWidget {
  const DatabasePage({super.key, required this.customers, required this.onRefresh});
  final List<Customer> customers;
  final Future<void> Function() onRefresh;

  @override
  State<DatabasePage> createState() => _DatabasePageState();
}

class _DatabasePageState extends State<DatabasePage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final results = widget.customers.where((c) =>
        c.name.toLowerCase().contains(q) || c.contractNumber.toLowerCase().contains(q) || c.phone.toLowerCase().contains(q)).toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Database konsumen', style: TextStyle(fontSize: 23, color: _ink, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('${widget.customers.length} data tersimpan di perangkat ini', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Cari nama, nomor kontrak, atau telepon...',
              hintStyle: const TextStyle(fontSize: 12),
              prefixIcon: const Icon(Icons.search_rounded, color: _purple),
              suffixIcon: _query.isNotEmpty ? IconButton(onPressed: () => setState(() => _query = ''), icon: const Icon(Icons.close_rounded)) : null,
            ),
          ),
        ]),
      ),
      Expanded(
        child: results.isEmpty
            ? _EmptyCard(
                icon: Icons.search_off_rounded,
                title: q.isEmpty ? 'Database masih kosong' : 'Data tidak ditemukan',
                subtitle: q.isEmpty ? 'Tekan tombol Tambah konsumen untuk mulai mengisi database.' : 'Coba kata kunci nama, nomor kontrak, atau nomor telepon lain.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 100),
                itemCount: results.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _CustomerListCard(
                  customer: results[index],
                  onTap: () async {
                    final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => CustomerDetailPage(customer: results[index])),
                    );
                    if (changed == true) await widget.onRefresh();
                  },
                ),
              ),
      ),
    ]);
  }
}

class _CustomerListCard extends StatelessWidget {
  const _CustomerListCard({required this.customer, required this.onTap});
  final Customer customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final remaining = customer.remainingMonthsAt(DateTime.now());
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [_purple.withValues(alpha: 0.95), _pink.withValues(alpha: 0.85)]), borderRadius: BorderRadius.circular(15)),
              child: Center(child: Text(customer.name.trim().isEmpty ? '?' : customer.name.trim()[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(customer.name, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text('Kontrak: ${customer.contractNumber}', style: const TextStyle(fontSize: 10, color: Colors.black54)),
              const SizedBox(height: 5),
              Text(_rupiah.format(customer.limitAmount), style: const TextStyle(fontSize: 11, color: _green, fontWeight: FontWeight.w800)),
            ])),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: remaining == 0 ? _green.withValues(alpha: 0.1) : _orange.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(10)),
                child: Text(remaining == 0 ? 'Tenor habis*' : 'Sisa $remaining bln', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: remaining == 0 ? _green : const Color(0xFFB66A14))),
              ),
              const SizedBox(height: 7),
              const Icon(Icons.chevron_right_rounded, color: Colors.black38, size: 20),
            ]),
          ]),
        ),
      ),
    );
  }
}

class CustomerFormPage extends StatefulWidget {
  const CustomerFormPage({super.key, this.customer});
  final Customer? customer;

  @override
  State<CustomerFormPage> createState() => _CustomerFormPageState();
}

class _CustomerFormPageState extends State<CustomerFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _contractController;
  late final TextEditingController _limitController;
  late final TextEditingController _promoController;
  late final TextEditingController _tenorController;
  late final TextEditingController _deviceController;
  final Set<String> _selectedVas = {};
  late DateTime _submissionDate;
  bool _saving = false;

  static const List<String> _vasOptions = ['Aman+', 'Santai 12', 'Santai 24', 'TECPRO'];

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _contractController = TextEditingController(text: c?.contractNumber ?? '');
    _limitController = TextEditingController(text: c == null ? '' : c.limitAmount.toString());
    _promoController = TextEditingController(text: c?.promo ?? '');
    _tenorController = TextEditingController(text: c == null ? '' : c.tenorMonths.toString());
    _deviceController = TextEditingController(text: c?.device ?? '');
    _submissionDate = c?.submissionDate ?? DateTime.now();
    _selectedVas.addAll(c?.vas ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _contractController.dispose();
    _limitController.dispose();
    _promoController.dispose();
    _tenorController.dispose();
    _deviceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _submissionDate,
      firstDate: DateTime(2010),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: _purple)), child: child!),
    );
    if (selected != null) setState(() => _submissionDate = selected);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final old = widget.customer;
    final customer = Customer(
      id: old?.id,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      contractNumber: _contractController.text.trim(),
      submissionDate: _submissionDate,
      limitAmount: int.tryParse(_limitController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      promo: _promoController.text.trim(),
      tenorMonths: int.parse(_tenorController.text.trim()),
      vas: _selectedVas.toList()..sort(),
      device: _deviceController.text.trim(),
      createdAt: old?.createdAt ?? DateTime.now(),
    );

    try {
      if (old == null) {
        await DatabaseService.instance.insert(customer);
      } else {
        await DatabaseService.instance.update(customer);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().toLowerCase().contains('unique')
          ? 'Nomor kontrak tersebut sudah ada di database.'
          : 'Data belum berhasil disimpan. Periksa kembali input Anda.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      setState(() => _saving = false);
    }
  }

  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.customer != null;
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(title: Text(isEdit ? 'Edit konsumen' : 'Input konsumen'), backgroundColor: _canvas),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 30), children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [_purple, Color(0xFF8975EF)]), borderRadius: BorderRadius.circular(20)),
            child: const Row(children: [
              Icon(Icons.assignment_ind_rounded, color: Colors.white, size: 30),
              SizedBox(width: 12),
              Expanded(child: Text('Lengkapi data pengajuan konsumen dengan teliti agar laporan selalu akurat.', style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4, fontWeight: FontWeight.w600))),
            ]),
          ),
          const SizedBox(height: 22),
          const _FormSectionTitle(title: 'Informasi konsumen', icon: Icons.person_rounded),
          const SizedBox(height: 12),
          _formField(controller: _nameController, label: 'Nama konsumen', hint: 'Masukkan nama lengkap', icon: Icons.person_outline_rounded, validator: _required, textCapitalization: TextCapitalization.words),
          const SizedBox(height: 11),
          _formField(controller: _phoneController, label: 'Nomor telepon', hint: 'Contoh: 081234567890', icon: Icons.phone_iphone_rounded, validator: _required, keyboardType: TextInputType.phone),
          const SizedBox(height: 11),
          _formField(controller: _contractController, label: 'Nomor kontrak', hint: 'Masukkan nomor kontrak', icon: Icons.confirmation_number_outlined, validator: _required),
          const SizedBox(height: 22),
          const _FormSectionTitle(title: 'Detail pengajuan', icon: Icons.description_rounded),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(16),
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Tanggal pengajuan', prefixIcon: Icon(Icons.calendar_today_rounded)),
              child: Text(_dateFormat.format(_submissionDate), style: const TextStyle(color: _ink, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 11),
          _formField(controller: _limitController, label: 'Limit yang didapatkan (Rp)', hint: 'Contoh: 15000000', icon: Icons.account_balance_wallet_outlined, validator: _required, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
          const SizedBox(height: 11),
          _formField(controller: _promoController, label: 'Promo yang diambil', hint: 'Contoh: Triple Zero / DP 0%', icon: Icons.local_offer_outlined, textCapitalization: TextCapitalization.sentences),
          const SizedBox(height: 11),
          _formField(controller: _tenorController, label: 'Tenor (bulan)', hint: 'Ketik sendiri, contoh: 12, 18, 24', icon: Icons.calendar_month_outlined, validator: (value) {
            if (value == null || value.trim().isEmpty) return 'Tenor wajib diisi';
            final number = int.tryParse(value.trim());
            if (number == null || number < 1 || number > 120) return 'Masukkan tenor 1 sampai 120 bulan';
            return null;
          }, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
          const SizedBox(height: 22),
          const _FormSectionTitle(title: 'VAS yang diambil', icon: Icons.verified_user_rounded),
          const SizedBox(height: 5),
          const Text('Pilih satu atau lebih layanan yang diambil konsumen.', style: TextStyle(color: Colors.black54, fontSize: 11)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: _vasOptions.map((vas) {
            final selected = _selectedVas.contains(vas);
            return FilterChip(
              selected: selected,
              label: Text(vas, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? Colors.white : _ink)),
              avatar: selected ? const Icon(Icons.check_circle_rounded, color: Colors.white, size: 17) : const Icon(Icons.add_circle_outline_rounded, color: _purple, size: 17),
              onSelected: (value) => setState(() => value ? _selectedVas.add(vas) : _selectedVas.remove(vas)),
              selectedColor: _purple,
              backgroundColor: Colors.white,
              side: BorderSide(color: selected ? _purple : const Color(0xFFE2E4EF)),
              showCheckmark: false,
            );
          }).toList()),
          const SizedBox(height: 22),
          const _FormSectionTitle(title: 'Produk', icon: Icons.smartphone_rounded),
          const SizedBox(height: 12),
          _formField(controller: _deviceController, label: 'HP yang diambil', hint: 'Contoh: Samsung Galaxy A56 5G', icon: Icons.phone_android_rounded, textCapitalization: TextCapitalization.words),
          const SizedBox(height: 28),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(backgroundColor: _purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))),
              icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_rounded),
              label: Text(_saving ? 'Menyimpan...' : (isEdit ? 'Simpan perubahan' : 'Simpan data konsumen'), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        decoration: InputDecoration(labelText: label, hintText: hint, prefixIcon: Icon(icon, size: 20)),
      );
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(color: _purple.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: _purple, size: 17)),
        const SizedBox(width: 9),
        Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 15)),
      ]);
}

class CustomerDetailPage extends StatelessWidget {
  const CustomerDetailPage({super.key, required this.customer});
  final Customer customer;

  Future<void> _edit(BuildContext context) async {
    final updated = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CustomerFormPage(customer: customer)));
    if (updated == true && context.mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus data konsumen?'),
        content: Text('Data ${customer.name} akan dihapus dari perangkat ini.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus'))],
      ),
    );
    if (confirm == true) {
      await DatabaseService.instance.delete(customer.id!);
      if (context.mounted) Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = customer.remainingMonthsAt(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Detail konsumen'), actions: [IconButton(onPressed: () => _edit(context), icon: const Icon(Icons.edit_rounded), tooltip: 'Edit data')]),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [_purple, _pink]), borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(customer.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22)),
            const SizedBox(height: 6),
            Text('No. kontrak: ${customer.contractNumber}', style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: _whiteMetric('LIMIT', _rupiah.format(customer.limitAmount))),
              const SizedBox(width: 10),
              Expanded(child: _whiteMetric('SISA TENOR', '$remaining dari ${customer.tenorMonths} bln')),
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        _DetailSection(title: 'Informasi konsumen', children: [
          _DetailRow(label: 'Nama', value: customer.name),
          _DetailRow(label: 'Nomor telepon', value: customer.phone),
          _DetailRow(label: 'Nomor kontrak', value: customer.contractNumber),
        ]),
        const SizedBox(height: 12),
        _DetailSection(title: 'Detail pengajuan', children: [
          _DetailRow(label: 'Tanggal pengajuan', value: _dateFormat.format(customer.submissionDate)),
          _DetailRow(label: 'Limit yang didapatkan', value: _rupiah.format(customer.limitAmount)),
          _DetailRow(label: 'Promo', value: customer.promo.isEmpty ? '-' : customer.promo),
          _DetailRow(label: 'Tenor awal', value: '${customer.tenorMonths} bulan'),
          _DetailRow(label: 'Sisa cicilan (estimasi)', value: '$remaining bulan'),
          _DetailRow(label: 'VAS', value: customer.vas.isEmpty ? '-' : customer.vas.join(', ')),
          _DetailRow(label: 'HP yang diambil', value: customer.device.isEmpty ? '-' : customer.device),
        ]),
        const SizedBox(height: 10),
        const Text('Catatan: sisa cicilan dihitung dari tanggal pengajuan. Tanggal cicilan pertama dapat berbeda sesuai kontrak sebenarnya.', style: TextStyle(fontSize: 10, color: Colors.black54, height: 1.45)),
        const SizedBox(height: 20),
        OutlinedButton.icon(onPressed: () => _edit(context), icon: const Icon(Icons.edit_rounded), label: const Text('Edit data konsumen')),
        TextButton.icon(onPressed: () => _delete(context), icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent), label: const Text('Hapus data', style: TextStyle(color: Colors.redAccent))),
      ]),
    );
  }
}

Widget _whiteMetric(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
      const SizedBox(height: 5),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900), maxLines: 1, overflow: TextOverflow.ellipsis),
    ]);

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 8),
          ...children,
        ]),
      );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54))),
          const Text(': ', style: TextStyle(fontSize: 11, color: Colors.black54)),
          Expanded(flex: 6, child: Text(value, style: const TextStyle(fontSize: 11, color: _ink, fontWeight: FontWeight.w700))),
        ]),
      );
}

enum _ReportPeriod { daily, weekly, monthly }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.customers, required this.onRefresh});
  final List<Customer> customers;
  final Future<void> Function() onRefresh;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  _ReportPeriod _period = _ReportPeriod.daily;
  int _offset = 0;
  bool _sharing = false;

  DateTime get _start {
    final now = DateTime.now();
    switch (_period) {
      case _ReportPeriod.daily:
        return DateTime(now.year, now.month, now.day).add(Duration(days: _offset));
      case _ReportPeriod.weekly:
        final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
        return monday.add(Duration(days: _offset * 7));
      case _ReportPeriod.monthly:
        return DateTime(now.year, now.month + _offset, 1);
    }
  }

  DateTime get _endExclusive {
    switch (_period) {
      case _ReportPeriod.daily:
        return _start.add(const Duration(days: 1));
      case _ReportPeriod.weekly:
        return _start.add(const Duration(days: 7));
      case _ReportPeriod.monthly:
        return DateTime(_start.year, _start.month + 1, 1);
    }
  }

  List<Customer> get _periodCustomers => widget.customers.where((c) =>
      !c.submissionDate.isBefore(_start) && c.submissionDate.isBefore(_endExclusive)).toList()
    ..sort((a, b) => a.submissionDate.compareTo(b.submissionDate));

  String get _periodLabel {
    switch (_period) {
      case _ReportPeriod.daily:
        return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_start);
      case _ReportPeriod.weekly:
        return '${DateFormat('d MMM', 'id_ID').format(_start)} – ${DateFormat('d MMM yyyy', 'id_ID').format(_endExclusive.subtract(const Duration(days: 1)))}';
      case _ReportPeriod.monthly:
        return DateFormat('MMMM yyyy', 'id_ID').format(_start);
    }
  }

  Future<void> _exportPdf() async {
    setState(() => _sharing = true);
    try {
      final bytes = await ReportService.createPdf(
        customers: _periodCustomers,
        title: _period == _ReportPeriod.daily ? 'Laporan Harian' : (_period == _ReportPeriod.weekly ? 'Laporan Mingguan' : 'Laporan Bulanan'),
        start: _start,
        endExclusive: _endExclusive,
      );
      final safePeriod = _periodLabel.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
      final prefix = _period == _ReportPeriod.daily ? 'Harian' : (_period == _ReportPeriod.weekly ? 'Mingguan' : 'Bulanan');
      await Printing.sharePdf(bytes: bytes, filename: 'DataBisa_${prefix}_$safePeriod.pdf');
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF belum berhasil dibuat: $error')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final periodCustomers = _periodCustomers;
    final totalLimit = periodCustomers.fold<int>(0, (sum, c) => sum + c.limitAmount);
    final vasTotal = periodCustomers.fold<int>(0, (sum, c) => sum + c.vas.length);

    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 30), children: [
      const Text('Laporan', style: TextStyle(fontSize: 23, color: _ink, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5),
      const Text('Pilih periode untuk melihat dan membagikan rekap PDF.', style: TextStyle(fontSize: 12, color: Colors.black54)),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          _periodButton('Harian', _ReportPeriod.daily),
          _periodButton('Mingguan', _ReportPeriod.weekly),
          _periodButton('Bulanan', _ReportPeriod.monthly),
        ]),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          IconButton(onPressed: () => setState(() => _offset--), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text(_periodLabel, textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 12))),
          IconButton(onPressed: _offset >= 0 ? null : () => setState(() => _offset++), icon: const Icon(Icons.chevron_right_rounded)),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _MetricCard(label: 'Total pengajuan', value: periodCustomers.length, icon: Icons.assignment_rounded, color: _purple, suffix: 'konsumen')),
        const SizedBox(width: 10),
        Expanded(child: _MoneyMetricCard(label: 'Total limit', value: totalLimit, icon: Icons.payments_rounded, color: _green)),
      ]),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          const Icon(Icons.verified_user_rounded, color: _pink),
          const SizedBox(width: 10),
          const Expanded(child: Text('Total pilihan VAS', style: TextStyle(fontSize: 12, color: _ink, fontWeight: FontWeight.w700))),
          Text('$vasTotal layanan', style: const TextStyle(fontSize: 13, color: _pink, fontWeight: FontWeight.w900)),
        ]),
      ),
      const SizedBox(height: 17),
      SizedBox(
        height: 52,
        child: FilledButton.icon(
          onPressed: _sharing ? null : _exportPdf,
          style: FilledButton.styleFrom(backgroundColor: _purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          icon: _sharing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.picture_as_pdf_rounded),
          label: Text(_sharing ? 'Menyiapkan PDF...' : 'Buat & bagikan laporan PDF', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
      const SizedBox(height: 22),
      const Text('Rincian pengajuan', style: TextStyle(fontSize: 17, color: _ink, fontWeight: FontWeight.w900)),
      const SizedBox(height: 10),
      if (periodCustomers.isEmpty)
        const _EmptyCard(icon: Icons.event_busy_rounded, title: 'Belum ada pengajuan', subtitle: 'Tidak ada konsumen yang tercatat pada periode ini.')
      else
        ...periodCustomers.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _CustomerListCard(customer: c, onTap: () async {
                final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CustomerDetailPage(customer: c)));
                if (changed == true) await widget.onRefresh();
              }),
            )),
      const SizedBox(height: 10),
      const Text('Perhitungan sisa cicilan adalah estimasi berdasarkan tanggal pengajuan, bukan informasi pembayaran aktual dari penyedia pembiayaan.', style: TextStyle(fontSize: 10, color: Colors.black54, height: 1.4)),
    ]);
  }

  Widget _periodButton(String label, _ReportPeriod value) {
    final selected = _period == value;
    return Expanded(child: GestureDetector(
      onTap: () => setState(() {
        _period = value;
        _offset = 0;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: selected ? _purple : Colors.transparent, borderRadius: BorderRadius.circular(12)),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: selected ? Colors.white : Colors.black54, fontWeight: FontWeight.w800, fontSize: 11)),
      ),
    ));
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 30), children: [
        const Text('Info aplikasi', style: TextStyle(fontSize: 23, color: _ink, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        const Text('Tentang Data Bisa dan penyimpanan data.', style: TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [_purple, _pink]), borderRadius: BorderRadius.circular(24)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.bolt_rounded, color: Colors.white, size: 42),
            SizedBox(height: 12),
            Text('DATA BISA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 1.5)),
            Text('Laporan lebih rapi, pencapaian lebih mudah dipantau.', style: TextStyle(color: Colors.white, fontSize: 12)),
            SizedBox(height: 14),
            Text('Versi 1.0.0', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 15),
        _InfoTile(icon: Icons.storage_rounded, color: _purple, title: 'Penyimpanan lokal', description: 'Data konsumen tersimpan di database lokal pada perangkat. Aplikasi tidak mengirim data ke server.'),
        const SizedBox(height: 10),
        _InfoTile(icon: Icons.picture_as_pdf_rounded, color: _pink, title: 'Laporan PDF', description: 'Laporan harian, mingguan, dan bulanan dapat dibuat lalu dibagikan melalui aplikasi di ponsel.'),
        const SizedBox(height: 10),
        _InfoTile(icon: Icons.calculate_rounded, color: _green, title: 'Estimasi sisa tenor', description: 'Sisa bulan dihitung dari tanggal pengajuan dan tenor yang Anda input. Cocokkan kembali dengan jadwal cicilan resmi.'),
        const SizedBox(height: 10),
        _InfoTile(icon: Icons.lock_rounded, color: _orange, title: 'Jaga kerahasiaan data', description: 'Database lokal belum dienkripsi. Aktifkan kunci layar perangkat, jangan bagikan PDF ke pihak yang tidak berwenang, dan pahami bahwa menghapus aplikasi dapat menghapus data lokal.'),
      ]);
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.color, required this.title, required this.description});
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 4),
            Text(description, style: const TextStyle(color: Colors.black54, fontSize: 10, height: 1.45)),
          ])),
        ]),
      );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: Column(children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: _purple.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(18)), child: Icon(icon, color: _purple, size: 28)),
          const SizedBox(height: 13),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 11, height: 1.4)),
        ]),
      );
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String _compactMoney(int value) {
  if (value >= 1000000000) return 'Rp ${(value / 1000000000).toStringAsFixed(1)} M';
  if (value >= 1000000) return 'Rp ${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)} jt';
  if (value >= 1000) return 'Rp ${(value / 1000).toStringAsFixed(0)} rb';
  return _rupiah.format(value);
}

Future<void> _openCustomerDetails(BuildContext context, Customer customer, Future<void> Function() onChanged) async {
  final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CustomerDetailPage(customer: customer)));
  if (changed == true) await onChanged();
}
