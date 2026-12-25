import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tembakau_id/app.dart';
import 'package:tembakau_id/core/utils/formatters.dart';
import 'package:tembakau_id/models/admin_model.dart';
import 'package:tembakau_id/models/beranda_model.dart';
import 'package:tembakau_id/models/label_karung_model.dart';
import 'package:tembakau_id/models/profil_saas_model.dart';
import 'package:tembakau_id/models/rekap_model.dart';
import 'package:tembakau_id/models/spk_model.dart';
import 'package:tembakau_id/models/transaksi_model.dart';
import 'package:tembakau_id/models/user_model.dart';
import 'package:tembakau_id/providers/auth_provider.dart';
import 'package:tembakau_id/ui/screens/admin/admin_barcode_page.dart';
import 'package:tembakau_id/ui/screens/petugas/petugas_shell.dart';
import 'package:tembakau_id/ui/screens/petugas/pos_timbang_page.dart';
import 'package:tembakau_id/ui/widgets/account_profile_page.dart';
import 'package:tembakau_id/ui/widgets/app_bar_profile_action.dart';
import 'package:tembakau_id/ui/widgets/app_toast.dart';
import 'package:tembakau_id/ui/widgets/dashboard_hero_layout.dart';
import 'package:tembakau_id/ui/widgets/kpi_card.dart';
import 'package:tembakau_id/ui/widgets/label_barcode_dialog.dart';
import 'package:tembakau_id/ui/widgets/live_clock_badge.dart';
import 'package:tembakau_id/ui/widgets/logout_confirm_dialog.dart';
import 'package:tembakau_id/ui/widgets/nota_preview_dialog.dart';
import 'package:tembakau_id/ui/widgets/photo_crop_dialog.dart';
import 'package:tembakau_id/ui/widgets/profile_detail_popup.dart';
import 'package:tembakau_id/ui/widgets/seven_day_chart.dart';
import 'package:tembakau_id/ui/widgets/spk_ba_dialog.dart';
import 'package:tembakau_id/ui/widgets/user_avatar_widget.dart';

void main() {
  group('Model JSON parsing & domain rules', () {
    test('BerandaData parses integer and double tonase safely', () {
      final model = BerandaData.fromJson({
        'user': {'nama': 'Bapak Samsul', 'role': 'pemilik', 'shift': 'Shift Pagi'},
        'tanggal_server': '2026-11-30',
        'ringkasan_hari_ini': {
          'total_tonase_kg': 420,
          'jumlah_bandol': 2,
          'total_nilai_pembelian': 21660000,
          'estimasi_hpp_per_kg': 51571,
        },
        'grafik_7_hari': [
          {'tanggal': '2026-11-24', 'label': 'Sel', 'total_kg': 260},
          {'tanggal': '2026-11-25', 'label': 'Rab', 'total_kg': 0},
          {'tanggal': '2026-11-30', 'label': 'Sen', 'total_kg': 420.5},
        ],
      });

      expect(model.user.nama, 'Bapak Samsul');
      expect(model.ringkasanHariIni.totalTonaseKg, 420.0);
      expect(model.ringkasanHariIni.estimasiHppPerKg, 51571);
      expect(model.grafik7Hari.length, 3);
      expect(model.grafik7Hari[1].totalKg, 0.0);
      expect(model.grafik7Hari[2].totalKg, 420.5);
    });

    test('HppTrenData & ProfilSaasData parse accurately', () {
      final hpp = HppTrenData.fromJson({
        'periode': {'tanggal_mulai': '2026-11-24', 'tanggal_selesai': '2026-11-30'},
        'ringkasan': {
          'total_transaksi': 12,
          'total_bersih_kg': 1770,
          'total_nilai_pembelian': 96320000,
          'rata_rata_hpp_per_kg': 54418,
        },
        'distribusi_grade': [
          {
            'nama_grade': 'Grade A',
            'total_kg': 550,
            'persentase': 31.07,
            'total_nilai': 38500000,
            'jumlah_karung': 6,
          },
        ],
        'tren_harian': [
          {
            'tanggal': '2026-11-24',
            'total_kg': 260,
            'total_harga': 13200000,
            'hpp_per_kg': 50769,
          },
        ],
      });

      expect(hpp.ringkasan.rataRataHppPerKg, 54418);
      expect(hpp.distribusiGrade.first.persentase, 31.07);
      expect(hpp.trenHarian.first.hppPerKg, 50769);

      final profil = ProfilSaasData.fromJson({
        'pemilik': {'id': 1, 'nama': 'Bapak Samsul', 'username': 'samsul', 'role': 'pemilik'},
        'pengguna_aktif': {'id': 1, 'nama': 'Bapak Samsul', 'role': 'pemilik'},
        'layanan_saas': {
          'nama_gudang': 'Gudang Tembakau Bapak Samsul',
          'nama_paket': 'Premium Enterprise',
          'status_aktif': true,
          'label_status': 'Premium Enterprise - AKTIF',
          'berlaku_hingga': '2027-11-30',
          'total_baris_tersimpan': 31,
          'kuota_baris_maks': 10000,
          'persentase_kuota': 0.31,
        },
      });

      expect(profil.layananSaas.statusAktif, isTrue);
      expect(profil.layananSaas.persentaseKuota, 0.31);
    });

    test('SPK Fuzzy-AHP, BA Decision Tree & NotaTransaksi parse accurately', () {
      final ba = BaPrediksiResult.fromJson({
        'kelas_mutu': 'Mutu Tinggi',
        'rekomendasi_grade': 'Grade A',
        'confidence': 0.94,
        'atribut_ternormalisasi': {'warna': 'tinggi'},
        'jalur_keputusan': ['Warna = Cerah / Kuning Keemasan (Tinggi)'],
      });
      expect(ba.confidence, 0.94);

      final spk = FuzzyAhpResult.fromJson({
        'skor_fuzzy_ahp': 0.8743,
        'rekomendasi_grade': 'Grade A',
        'rentang_harga_per_kg': {'min': 60000, 'max': 70000, 'acuan': 65000},
        'bobot_kriteria': {'c1': 0.35, 'c2': 0.30, 'c3': 0.20, 'c4': 0.15},
      });
      expect(spk.skorFuzzyAhp, 0.8743);
      expect(spk.rentangHargaPerKg.acuan, 65000);

      final nota = NotaTransaksi.fromJson({
        'id_transaksi': 13,
        'no_nota': 'TBK-20261130-003',
        'nama_gudang': 'Gudang Tembakau Bapak Samsul',
        'tanggal_waktu': '2026-11-30 22:15:00',
        'tanggal_cetak': '30/11/2026 22:15 WIB',
        'petugas': {'id': 2, 'nama': 'Petugas Sortir', 'shift': 'Shift Pagi'},
        'bandol': {'id': 1, 'barcode_id': 'BND-0824', 'nama_bandol': 'Mas Beni'},
        'items': [
          {
            'no': 1,
            'id_detail': 20,
            'kode_tali': 'TL-A01',
            'nama_grade': 'Grade A',
            'harga_per_kg': 50000,
            'berat_kotor_kg': 122,
            'potongan_kg': 2,
            'berat_bersih_kg': 120,
            'subtotal': 6000000,
          },
        ],
        'ringkasan': {
          'jumlah_karung': 1,
          'total_kotor_kg': 122,
          'total_potongan_kg': 2,
          'total_bersih_kg': 120,
          'total_harga': 6000000,
        },
      });
      expect(nota.noNota, 'TBK-20261130-003');
      expect(nota.items.first.beratBersihKg, 120.0);
    });

    test('KarungDraftItem enforces > 2kg validation and -2kg tare preview', () {
      final invalidItem = KarungDraftItem(
        kodeTali: 'TL-A01',
        hargaPerKg: 70000,
        beratKotorKg: 2.0,
      );
      expect(invalidItem.isValidBerat, isFalse);
      expect(invalidItem.estimasiBersihKg, 0.0);

      final validItem = KarungDraftItem(
        idLabelKarung: 11,
        kodeLabel: 'KRN-20261223-001',
        kodeTali: 'TL-A01',
        hargaPerKg: 70000,
        beratKotorKg: 52.0,
        penilaianMutu: const PenilaianMutuInput(
          c1Warna: 5,
          c2Kekeringan: 4,
          c3Aroma: 5,
          c4Kerapian: 4,
        ),
      );
      expect(validItem.isValidBerat, isTrue);
      expect(validItem.estimasiBersihKg, 50.0);
      expect(validItem.estimasiSubtotal, 3500000);
      expect(validItem.toRequestJson()['id_label_karung'], 11);
      expect(validItem.toRequestJson()['penilaian_mutu']['c1_warna'], 5);
    });

    test('LabelKarungItem parses JSON including bandol, weights, status, and mutu', () {
      final label = LabelKarungItem.fromJson({
        'id': 11,
        'kode_label': 'KRN-20261223-001',
        'nama_gudang': 'Gudang Tembakau Bapak Samsul',
        'id_bandol': 1,
        'id_grade': 1,
        'kode_tali': 'TL-A01',
        'nama_grade': 'Grade A',
        'harga_per_kg': 72000,
        'berat_kotor_kg': 62.5,
        'potongan_kg': 2,
        'berat_bersih_kg': 60.5,
        'subtotal': 4356000,
        'status': 'TERSEDIA',
        'penilaian_mutu': {
          'c1_warna': 5,
          'c2_kekeringan': 4,
          'c3_aroma': 4,
          'c4_kerapian': 5,
        },
        'bandol': {
          'id': 1,
          'barcode_id': 'BND-0824',
          'nama_bandol': 'Mas Beni',
          'asal_daerah': 'Temanggung',
        },
      });

      expect(label.kodeLabel, 'KRN-20261223-001');
      expect(label.isTersedia, isTrue);
      expect(label.isTerpakai, isFalse);
      expect(label.hasBerat, isTrue);
      expect(label.beratKotorKg, 62.5);
      expect(label.beratBersihKg, 60.5);
      expect(label.subtotal, 4356000);
      expect(label.penilaianMutu?.c1Warna, 5);
      expect(label.bandol.barcodeId, 'BND-0824');

      final preWeigh = LabelKarungItem.fromJson({
        'id': 12,
        'kode_label': 'KRN-20261225-002',
        'id_bandol': 1,
        'kode_tali': 'TL-A01',
        'nama_grade': 'Grade A',
        'harga_per_kg': 70000,
        'berat_kotor_kg': null,
        'potongan_kg': 2,
        'berat_bersih_kg': null,
        'subtotal': null,
        'status': 'TERSEDIA',
        'bandol': {
          'id': 1,
          'barcode_id': 'BND-0824',
          'nama_bandol': 'Mas Beni',
        },
      });
      expect(preWeigh.hasBerat, isFalse);
      expect(preWeigh.beratKotorKg, isNull);
      expect(preWeigh.beratBersihKg, isNull);
      expect(preWeigh.subtotal, isNull);
    });
  });

  group('LoginScreen widget tests', () {
    testWidgets('Renders LoginScreen and fills demo accounts', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthProvider();
      await auth.initialize();

      await tester.pumpWidget(TembakauIdApp(authProviderOverride: auth));
      await tester.pumpAndSettle();

      expect(find.text('TembakauID'), findsOneWidget);
      expect(find.text('Admin Sistem'), findsOneWidget);
      expect(find.text('Petugas Sortir'), findsOneWidget);
      expect(find.text('Pemilik Gudang'), findsOneWidget);

      await tester.tap(find.text('Admin Sistem'));
      await tester.pump();

      final fields = tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();
      expect(fields[0].controller?.text, 'admin');
      expect(fields[1].controller?.text, 'password123');
    });

    test('AdminOverviewData and AdminUserItem parse accurately', () {
      final overview = AdminOverviewData.fromJson({
        'ringkasan_sistem': {
          'total_pengguna': 3,
          'pengguna_aktif': 3,
          'jumlah_admin': 1,
          'jumlah_pemilik': 1,
          'jumlah_petugas': 1,
          'total_transaksi': 0,
          'total_bandol': 0,
        },
        'layanan_saas': {
          'id': 1,
          'nama_gudang': 'Gudang Tembakau Bapak Samsul',
          'nama_paket': 'Premium Enterprise',
          'status_aktif': true,
          'berlaku_hingga': '2027-11-30',
          'total_baris_tersimpan': 0,
          'kuota_baris_maks': 10000,
          'persentase_kuota': 0,
        },
      });
      expect(overview.ringkasanSistem.jumlahAdmin, 1);
      expect(overview.layananSaas.statusAktif, isTrue);

      final userItem = AdminUserItem.fromJson({
        'id': 1,
        'nama': 'Bapak Samsul',
        'username': 'samsul',
        'role': 'pemilik',
        'shift': 'Shift Pagi',
        'is_active': true,
        'transaksi_count': 0,
      });
      expect(userItem.role, 'pemilik');
      expect(userItem.isActive, isTrue);
    });

    testWidgets('No text overflow on narrow 360px phone layout', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: KpiCard(
                          title: 'Nilai Pembelian Hari Ini',
                          value: 'Rp 999.999.999',
                          icon: Icons.payments_outlined,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: KpiCard(
                          title: 'Tonase Bersih Hari Ini',
                          value: '12.450,5 kg',
                          icon: Icons.scale,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  SevenDayChart(
                    items: [
                      GrafikHariItem(tanggal: '2026-11-24', label: 'Sel', totalKg: 260),
                      GrafikHariItem(tanggal: '2026-11-25', label: 'Rab', totalKg: 0),
                      GrafikHariItem(tanggal: '2026-11-26', label: 'Kam', totalKg: 300),
                      GrafikHariItem(tanggal: '2026-11-27', label: 'Jum', totalKg: 230),
                      GrafikHariItem(tanggal: '2026-11-28', label: 'Sab', totalKg: 250),
                      GrafikHariItem(tanggal: '2026-11-29', label: 'Min', totalKg: 310),
                      GrafikHariItem(tanggal: '2026-11-30', label: 'Sen', totalKg: 420),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rp 999.999.999'), findsOneWidget);
      final barChart = tester.widget<BarChart>(find.byType(BarChart));
      expect(barChart.data.barGroups[0].showingTooltipIndicators, [0]);
      expect(barChart.data.barGroups[1].showingTooltipIndicators, isEmpty);
      expect(SevenDayChart.formatBarLabel(260), '260');
      expect(SevenDayChart.formatBarLabel(42.5), '42,5');
      expect(SevenDayChart.formatBarLabel(12500), '12.5k');
      expect(tester.takeException(), isNull);
    });

    testWidgets('SevenDayChart shows empty message when all 7 days are zero', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: SevenDayChart(
                items: [
                  GrafikHariItem(tanggal: '2026-11-28', label: 'Sab', totalKg: 0),
                  GrafikHariItem(tanggal: '2026-11-29', label: 'Min', totalKg: 0),
                  GrafikHariItem(tanggal: '2026-11-30', label: 'Sen', totalKg: 0),
                  GrafikHariItem(tanggal: '2026-12-01', label: 'Sel', totalKg: 0),
                  GrafikHariItem(tanggal: '2026-12-02', label: 'Rab', totalKg: 0),
                  GrafikHariItem(tanggal: '2026-12-03', label: 'Kam', totalKg: 0),
                  GrafikHariItem(tanggal: '2026-12-04', label: 'Jum', totalKg: 0),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Belum ada transaksi'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiveClockBadge formats WIB date/time accurately without overflow', (
      tester,
    ) async {
      final wib = AppFormatters.toWib(DateTime.utc(2026, 12, 4, 0, 48, 39));
      expect(AppFormatters.formatIndoDateWib(wib), 'Jumat, 04 Des 2026');
      expect(AppFormatters.formatClockWib(wib), '07:48:39 WIB');

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: LiveClockBadge(onDarkHero: false),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('WIB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DashboardHeroLayout renders cleanly on narrow 360px screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardHeroLayout(
              userName: 'Bapak Samsul Gudang Utama',
              userSubtitle: 'Pemilik Gudang • Shift Pagi',
              roleBadge: 'PEMILIK',
              userFotoProfil: null,
              headlineLabel: 'Nilai Pembelian Hari Ini',
              headlineValue: 'Rp 125.500.000',
              innerCardTitle: 'Gudang Tembakau Bapak Samsul',
              innerCardSubtitle: 'Premium Enterprise • s/d 30 Nov 2027',
              innerCardBadge: 'AKTIF',
              stripMetrics: const [
                HeroStripMetric(label: 'Tonase', value: '2.450 kg'),
                HeroStripMetric(label: 'Bandol', value: '12 Mitra'),
                HeroStripMetric(label: 'Est. HPP/kg', value: 'Rp 51.224'),
              ],
              bodyChildren: const [
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Grafik Tren'),
                  ),
                ),
              ],
              onRefresh: () async {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Rp 125.500.000'), findsOneWidget);
      expect(find.text('AKTIF'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LogoutConfirmHelper opens confirmation dialog and cancels cleanly', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthProvider();
      await auth.initialize();

      bool? result;
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await LogoutConfirmHelper.confirmAndLogout(
                        context,
                        auth,
                      );
                    },
                    child: const Text('Keluar'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Keluar'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Ya, Keluar'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
      expect(tester.takeException(), isNull);
    });

    test('fotoProfil parses across UserModel, BerandaUserInfo, and AdminUserItem', () {
      const sampleUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+X2Z0AAAAASUVORK5CYII=';

      final user = UserModel.fromJson({
        'id': 2,
        'nama': 'Budi Sortir',
        'username': 'petugas',
        'role': 'petugas',
        'shift': 'Shift Pagi',
        'is_active': true,
        'foto_profil': sampleUri,
      });
      expect(user.fotoProfil, sampleUri);

      final berandaUser = BerandaUserInfo.fromJson({
        'nama': 'Bapak Samsul',
        'role': 'pemilik',
        'shift': 'Shift Pagi',
        'foto_profil': sampleUri,
      });
      expect(berandaUser.fotoProfil, sampleUri);

      final adminItem = AdminUserItem.fromJson({
        'id': 3,
        'nama': 'Admin Gudang',
        'username': 'admin',
        'role': 'admin',
        'shift': 'Full Access',
        'is_active': true,
        'transaksi_count': 0,
        'foto_profil': sampleUri,
      });
      expect(adminItem.fotoProfil, sampleUri);
    });

    testWidgets('UserAvatarWidget & AppBarProfileAction render with name below icon', (
      tester,
    ) async {
      const sampleUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+X2Z0AAAAASUVORK5CYII=';
      const user = UserModel(
        id: 1,
        nama: 'Bapak Samsul',
        username: 'samsul',
        role: 'pemilik',
        shift: 'Shift Pagi',
        fotoProfil: sampleUri,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              toolbarHeight: 64,
              backgroundColor: const Color(0xFF1B4D3E),
              title: const Text('Stok & Gudang'),
              actions: const [AppBarProfileAction(user: user)],
            ),
            body: const Center(
              child: UserAvatarWidget(
                fotoProfil: null,
                radius: 20,
                onDarkBackground: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      expect(find.text('Bapak Samsul'), findsOneWidget);

      final avatarPos = tester.getCenter(find.byType(AppBarProfileAction));
      final namePos = tester.getCenter(find.text('Bapak Samsul'));
      expect(namePos.dy, greaterThan(avatarPos.dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Only Admin sees photo edit controls in AccountProfilePage & ProfileDetailPopup', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthProvider();
      await auth.initialize();

      const adminUser = UserModel(
        id: 3,
        nama: 'Admin Gudang',
        username: 'admin',
        role: 'admin',
        shift: 'Full Access',
      );
      const petugasUser = UserModel(
        id: 2,
        nama: 'Budi Sortir',
        username: 'petugas',
        role: 'petugas',
        shift: 'Shift Pagi',
      );

      auth.setTestUser(petugasUser);
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: const MaterialApp(
            home: Scaffold(body: AccountProfilePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ubah Foto Profil'), findsNothing);

      auth.setTestUser(adminUser);
      await tester.pumpAndSettle();
      expect(find.text('Ubah Foto Profil'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => ProfileDetailPopup.show(context),
                  child: const Text('Buka Profil'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Foto'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      auth.setTestUser(petugasUser);
      await tester.tap(find.text('Buka Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Foto'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PhotoCropDialog displays interactive crop frame on 360px screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sampleBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+X2Z0AAAAASUVORK5CYII=',
      );

      String? croppedResult = 'unset';
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  croppedResult = await PhotoCropDialog.show(
                    context,
                    imageBytes: sampleBytes,
                  );
                },
                child: const Text('Buka Crop'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Crop'));
      await tester.pumpAndSettle();

      expect(find.text('Atur Bingkai Foto'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Gunakan Foto'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(croppedResult, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppToast.show renders centered Logout-style modal dialog', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => AppToast.show(
                    context,
                    title: 'Simpan Berhasil',
                    message: 'Data transaksi telah dicatat ke database.',
                    type: ToastType.success,
                  ),
                  child: const Text('Tampilkan Pesan'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Tampilkan Pesan'));
      await tester.pumpAndSettle();

      expect(find.text('Simpan Berhasil'), findsOneWidget);
      expect(find.text('Data transaksi telah dicatat ke database.'), findsOneWidget);
      expect(find.byType(AnimatedMessageIcon), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Simpan Berhasil'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AnimatedMessageIcon renders cleanly for all ToastType variants', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                AnimatedMessageIcon(
                  type: ToastType.success,
                  color: Colors.green,
                  backgroundColor: Color(0xFFE8F5E9),
                ),
                AnimatedMessageIcon(
                  type: ToastType.error,
                  color: Colors.red,
                  backgroundColor: Color(0xFFFFEBEE),
                ),
                AnimatedMessageIcon(
                  type: ToastType.warning,
                  color: Colors.orange,
                  backgroundColor: Color(0xFFFFF4E5),
                ),
                AnimatedMessageIcon(
                  type: ToastType.info,
                  color: Colors.teal,
                  backgroundColor: Color(0xFFE6F0EC),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.byType(AnimatedMessageIcon), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Server config shows all IP presets and displays server-done icon on save', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final auth = AuthProvider();
      await auth.initialize();

      expect(
        auth.baseUrl,
        'https://tembakauid-api-production.up.railway.app/api',
      );

      await tester.pumpWidget(TembakauIdApp(authProviderOverride: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();

      expect(find.text('Cloud Railway (Online)'), findsOneWidget);
      expect(find.text('HP 1 Wi-Fi (192.168.1.6)'), findsOneWidget);
      expect(find.text('Hotspot HP (192.168.43.1)'), findsOneWidget);
      expect(find.text('HP Kabel USB / Laptop (127.0.0.1)'), findsOneWidget);
      expect(find.text('Emulator Android (10.0.2.2)'), findsOneWidget);

      await tester.tap(find.text('HP 1 Wi-Fi (192.168.1.6)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Server API Diperbarui'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done_rounded), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(auth.baseUrl, 'http://192.168.1.6:8000/api');

      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cloud Railway (Online)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(
        auth.baseUrl,
        'https://tembakauid-api-production.up.railway.app/api',
      );
      expect(tester.takeException(), isNull);
    });

    test('RekapHarianResponse parses daftar_transaksi accurately', () {
      final rekap = RekapHarianResponse.fromJson({
        'tanggal': '2026-12-04',
        'data': [
          {
            'id_bandol': 1,
            'barcode_id': 'BND-0824',
            'nama_bandol': 'Mas Beni',
            'jumlah_transaksi': 1,
            'total_bersih_kg': 50.0,
            'total_harga': 3500000,
          },
        ],
        'daftar_transaksi': [
          {
            'id_transaksi': 11,
            'no_nota': 'TBK-20261204-001',
            'id_bandol': 1,
            'barcode_id': 'BND-0824',
            'nama_bandol': 'Mas Beni',
            'waktu': '09:15 WIB',
            'total_bersih_kg': 50.0,
            'total_harga': 3500000,
          },
        ],
      });
      expect(rekap.daftarTransaksi.length, 1);
      expect(rekap.daftarTransaksi.first.noNota, 'TBK-20261204-001');
      expect(rekap.daftarTransaksi.first.idTransaksi, 11);
    });

    testWidgets(
      'PosTimbang keeps manual barcode TextField and triggers camera scan icon',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final auth = AuthProvider();
        await auth.initialize();
        auth.setTestUser(
          const UserModel(
            id: 3,
            nama: 'Petugas Sortir',
            username: 'petugas',
            role: 'petugas',
            shift: 'Shift Pagi',
          ),
        );

        auth.apiClient.dio.interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/bandol') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {'status': 'success', 'data': []},
                  ),
                );
              }
              if (options.path == '/master-grade') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {'status': 'success', 'data': []},
                  ),
                );
              }
              if (options.path == '/bandol/scan/BND-0824') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'id': 1,
                        'barcode_id': 'BND-0824',
                        'nama_bandol': 'Mas Beni',
                        'asal_daerah': 'Temanggung',
                      },
                    },
                  ),
                );
              }
              return handler.next(options);
            },
          ),
        );

        var cameraTriggered = false;
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: MaterialApp(
              home: Scaffold(
                body: PosTimbangPage(
                  cameraScannerOverride: (_) async {
                    cameraTriggered = true;
                    return 'BND-0824';
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Barcode ID Mitra Bandol'), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

        await tester.tap(find.byIcon(Icons.camera_alt_rounded));
        await tester.pumpAndSettle();

        expect(cameraTriggered, isTrue);
        expect(
          find.text('Mitra ditemukan: Mas Beni (BND-0824)'),
          findsOneWidget,
        );
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('Mas Beni (BND-0824)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'NotaPreviewDialog renders cleanly without overflow on narrow 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues({});
        final auth = AuthProvider();
        await auth.initialize();

        auth.apiClient.dio.interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/transaksi/1/nota') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'nama_gudang': 'Gudang Tembakau Bapak Samsul',
                        'no_nota': 'TBK-20261223-001',
                        'tanggal_cetak': '23 Des 2026 12:30 WIB',
                        'petugas': {
                          'nama': 'Petugas Sortir',
                          'shift': 'Shift Pagi',
                        },
                        'bandol': {
                          'barcode_id': 'BND-0824',
                          'nama_bandol': 'Mas Beni',
                          'asal_daerah': 'Temanggung',
                        },
                        'items': [
                          {
                            'no': 1,
                            'kode_tali': 'TL-A01',
                            'nama_grade': 'Grade A',
                            'harga_per_kg': 70000,
                            'berat_kotor_kg': 52.0,
                            'potongan_kg': 2.0,
                            'berat_bersih_kg': 50.0,
                            'subtotal': 3500000,
                          },
                        ],
                        'ringkasan': {
                          'jumlah_karung': 1,
                          'total_kotor_kg': 52.0,
                          'total_potongan_kg': 2.0,
                          'total_bersih_kg': 50.0,
                          'total_harga': 3500000,
                        },
                      },
                    },
                  ),
                );
              }
              return handler.next(options);
            },
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(
              home: Scaffold(body: NotaPreviewDialog(idTransaksi: 1)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nota Transaksi Timbang'), findsOneWidget);
        expect(find.text('TBK-20261223-001'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AdminBarcodePage creates barcode label and opens LabelBarcodeDialog without overflow on 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues({});
        final auth = AuthProvider();
        await auth.initialize();

        Map<String, dynamic>? postedBody;
        auth.apiClient.dio.interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/bandol') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': [
                        {
                          'id': 1,
                          'barcode_id': 'BND-0824',
                          'nama_bandol': 'Mas Beni',
                          'asal_daerah': 'Temanggung',
                        },
                      ],
                    },
                  ),
                );
              }
              if (options.path == '/master-grade') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': [
                        {
                          'id': 1,
                          'kode_tali': 'TL-A01',
                          'nama_grade': 'Grade A',
                          'harga_per_kg': 70000,
                        },
                      ],
                    },
                  ),
                );
              }
              if (options.path == '/admin/labels' &&
                  options.method.toUpperCase() == 'GET') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {'status': 'success', 'data': []},
                  ),
                );
              }
              if (options.path == '/admin/labels' &&
                  options.method.toUpperCase() == 'POST') {
                postedBody = Map<String, dynamic>.from(options.data as Map);
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 201,
                    data: {
                      'status': 'success',
                      'data': {
                        'id': 11,
                        'kode_label': 'KRN-20261223-001',
                        'nama_gudang': 'Gudang Tembakau Bapak Samsul',
                        'id_bandol': 1,
                        'id_grade': 1,
                        'kode_tali': 'TL-A01',
                        'nama_grade': 'Grade A',
                        'harga_per_kg': 70000,
                        'berat_kotor_kg': null,
                        'potongan_kg': 2.0,
                        'berat_bersih_kg': null,
                        'subtotal': null,
                        'status': 'TERSEDIA',
                        'bandol': {
                          'id': 1,
                          'barcode_id': 'BND-0824',
                          'nama_bandol': 'Mas Beni',
                          'asal_daerah': 'Temanggung',
                        },
                      },
                    },
                  ),
                );
              }
              return handler.next(options);
            },
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(
              home: Scaffold(body: AdminBarcodePage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Buat Barcode Karung Tembakau'), findsOneWidget);
        expect(find.text('Berat Kotor (kg) *'), findsNothing);
        final createBtn = find.text('Buat & Cetak Barcode');
        await tester.drag(find.byType(ListView), const Offset(0, -320));
        await tester.pumpAndSettle();
        await tester.ensureVisible(createBtn);
        await tester.pumpAndSettle();
        await tester.tap(createBtn);
        await tester.pumpAndSettle();

        expect(postedBody?['id_bandol'], 1);
        expect(postedBody?['kode_tali'], 'TL-A01');
        expect(postedBody?.containsKey('berat_kotor_kg'), isFalse);
        expect(find.text('Barcode Berhasil Dibuat'), findsOneWidget);

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        final dialogFinder = find.byType(LabelBarcodeDialog);
        expect(dialogFinder, findsOneWidget);
        expect(
          find.descendant(
            of: dialogFinder,
            matching: find.text('Stiker Barcode Karung'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dialogFinder,
            matching: find.text('SIAP TEMPEL & TIMBANG'),
          ),
          findsOneWidget,
        );
        final dialogMitraFinder = find.descendant(
          of: dialogFinder,
          matching: find.text('Mas Beni (BND-0824)'),
        );
        final dialogGradeFinder = find.descendant(
          of: dialogFinder,
          matching: find.text('TL-A01 • Grade A'),
        );
        final dialogHargaFinder = find.descendant(
          of: dialogFinder,
          matching: find.text('Rp 70.000 / kg'),
        );
        expect(dialogMitraFinder, findsOneWidget);
        expect(dialogGradeFinder, findsOneWidget);
        expect(dialogHargaFinder, findsOneWidget);
        final dialogMitraX = tester.getTopLeft(dialogMitraFinder).dx;
        final dialogGradeX = tester.getTopLeft(dialogGradeFinder).dx;
        final dialogHargaX = tester.getTopLeft(dialogHargaFinder).dx;
        expect(dialogGradeX, closeTo(dialogMitraX, 0.01));
        expect(dialogHargaX, closeTo(dialogMitraX, 0.01));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PosTimbangPage scans KRN label to auto-fill karung row and submits id_label_karung',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final auth = AuthProvider();
        await auth.initialize();

        Map<String, dynamic>? submittedTx;
        auth.apiClient.dio.interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/bandol') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': [
                        {
                          'id': 1,
                          'barcode_id': 'BND-0824',
                          'nama_bandol': 'Mas Beni',
                          'asal_daerah': 'Temanggung',
                        },
                      ],
                    },
                  ),
                );
              }
              if (options.path == '/master-grade') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': [
                        {
                          'id': 1,
                          'kode_tali': 'TL-A01',
                          'nama_grade': 'Grade A',
                          'harga_per_kg': 70000,
                        },
                      ],
                    },
                  ),
                );
              }
              if (options.path == '/label-karung/scan/KRN-20261223-001') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'id': 11,
                        'kode_label': 'KRN-20261223-001',
                        'nama_gudang': 'Gudang Tembakau Bapak Samsul',
                        'id_bandol': 1,
                        'id_grade': 1,
                        'kode_tali': 'TL-A01',
                        'nama_grade': 'Grade A',
                        'harga_per_kg': 72000,
                        'berat_kotor_kg': null,
                        'potongan_kg': 2.0,
                        'berat_bersih_kg': null,
                        'subtotal': null,
                        'status': 'TERSEDIA',
                        'penilaian_mutu': {
                          'c1_warna': 5,
                          'c2_kekeringan': 4,
                          'c3_aroma': 4,
                          'c4_kerapian': 5,
                        },
                        'bandol': {
                          'id': 1,
                          'barcode_id': 'BND-0824',
                          'nama_bandol': 'Mas Beni',
                          'asal_daerah': 'Temanggung',
                        },
                      },
                    },
                  ),
                );
              }
              if (options.path == '/transaksi' &&
                  options.method.toUpperCase() == 'POST') {
                submittedTx = Map<String, dynamic>.from(options.data as Map);
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 201,
                    data: {
                      'status': 'success',
                      'data': {
                        'id_transaksi': 99,
                        'no_nota': 'TBK-20261223-099',
                        'nama_bandol': 'Mas Beni',
                        'total_kotor_kg': 58.5,
                        'total_potongan_kg': 2.0,
                        'total_bersih_kg': 56.5,
                        'total_harga': 4068000,
                      },
                    },
                  ),
                );
              }
              if (options.path == '/transaksi/99/nota') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'nama_gudang': 'Gudang Tembakau Bapak Samsul',
                        'no_nota': 'TBK-20261223-099',
                        'tanggal_cetak': '23 Des 2026 14:30 WIB',
                        'petugas': {
                          'nama': 'Petugas Sortir',
                          'shift': 'Shift Pagi',
                        },
                        'bandol': {
                          'barcode_id': 'BND-0824',
                          'nama_bandol': 'Mas Beni',
                          'asal_daerah': 'Temanggung',
                        },
                        'items': [
                          {
                            'no': 1,
                            'kode_tali': 'TL-A01',
                            'nama_grade': 'Grade A',
                            'harga_per_kg': 72000,
                            'berat_kotor_kg': 58.5,
                            'potongan_kg': 2.0,
                            'berat_bersih_kg': 56.5,
                            'subtotal': 4068000,
                          },
                        ],
                        'ringkasan': {
                          'jumlah_karung': 1,
                          'total_kotor_kg': 58.5,
                          'total_potongan_kg': 2.0,
                          'total_bersih_kg': 56.5,
                          'total_harga': 4068000,
                        },
                      },
                    },
                  ),
                );
              }
              return handler.next(options);
            },
          ),
        );

        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(1.15)),
                child: Scaffold(
                  body: PosTimbangPage(
                    cameraScannerOverride: (_) async => 'KRN-20261223-001',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.camera_alt_rounded));
        await tester.pumpAndSettle();

        if (find.text('OK').evaluate().isNotEmpty) {
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();
        }

        expect(find.text('Timbang Stiker Barcode Karung'), findsOneWidget);
        expect(find.text('Mas Beni (BND-0824)'), findsNWidgets(2));
        expect(find.text('Temanggung'), findsOneWidget);
        expect(find.text('Stiker: KRN-20261223-001'), findsOneWidget);
        expect(find.text('TL-A01 • Grade A'), findsOneWidget);
        expect(find.text('Rp 72.000 / kg'), findsOneWidget);
        expect(find.text('5/4/4/5'), findsOneWidget);
        // Pastikan kolom nilai detail barcode & ringkasan lurus satu sama lain secara vertikal
        final mitraRowX =
            tester.getTopLeft(find.text('Mas Beni (BND-0824)').last).dx;
        final daerahX = tester.getTopLeft(find.text('Temanggung')).dx;
        final gradeX = tester.getTopLeft(find.text('TL-A01 • Grade A')).dx;
        final hargaX = tester.getTopLeft(find.text('Rp 72.000 / kg')).dx;
        final mutuX = tester.getTopLeft(find.text('5/4/4/5')).dx;
        expect(daerahX, closeTo(mitraRowX, 0.01));
        expect(gradeX, closeTo(mitraRowX, 0.01));
        expect(hargaX, closeTo(mitraRowX, 0.01));
        expect(mutuX, closeTo(mitraRowX, 0.01));
        expect(find.text('Scan Stiker'), findsOneWidget);
        expect(find.text('Tambah Karung'), findsNothing);
        expect(find.text('Ganti Bandol'), findsNothing);
        expect(find.text('Uji BA/SPK'), findsNothing);
        expect(find.text('Ubah BA/SPK'), findsNothing);
        // Tidak ada form TextField harga di Pos Timbang
        expect(find.byType(TextField), findsOneWidget);
        expect(
          find.text('Scan OK — masukkan berat (> 2 kg)'),
          findsOneWidget,
        );
        expect(find.text('Rp 0'), findsOneWidget);

        // Petugas menimbang karung lalu hanya mengisi berat kotor (58.5 kg) dan subtotal berubah otomatis
        final beratField = find.widgetWithText(TextField, 'Berat Kotor (kg)');
        expect(tester.widget<TextField>(beratField).readOnly, isFalse);
        expect(tester.widget<TextField>(beratField).enabled, isNot(false));
        await tester.enterText(beratField, '58.5');
        await tester.pumpAndSettle();

        expect(find.text('56,5 kg'), findsOneWidget);
        expect(find.text('Rp 4.068.000'), findsOneWidget);
        final bersihX = tester.getTopLeft(find.text('56,5 kg')).dx;
        final subtotalX = tester.getTopLeft(find.text('Rp 4.068.000')).dx;
        expect(bersihX, closeTo(subtotalX, 0.01));

        final submitBtn = find.text('Simpan & Cetak Nota');
        await tester.scrollUntilVisible(
          submitBtn,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        if (find.text('OK').evaluate().isNotEmpty) {
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();
        }

        expect(submittedTx?['id_bandol'], 1);
        final items = submittedTx?['items'] as List?;
        expect(items, isNotNull);
        expect(items!.length, 1);
        expect((items.first as Map)['id_label_karung'], 11);
        expect((items.first as Map)['berat_kotor_kg'], 58.5);
        expect(find.text('TBK-20261223-099'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SpkBaDialog renders cleanly without right overflow on narrow 360px phone',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final auth = AuthProvider();
        await auth.initialize();

        auth.apiClient.dio.interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/ba/prediksi-mutu') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'kelas_mutu': 'Mutu Tinggi',
                        'rekomendasi_grade': 'Grade A',
                        'confidence': 0.94,
                        'atribut_ternormalisasi': {'warna': 'tinggi'},
                        'jalur_keputusan': ['Warna Tinggi -> Grade A'],
                      },
                    },
                  ),
                );
              }
              if (options.path == '/spk/hitung-grade') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'skor_fuzzy_ahp': 0.875,
                        'rekomendasi_grade': 'Grade A',
                        'rentang_harga_per_kg': {
                          'min': 68000,
                          'max': 75000,
                          'acuan': 72000,
                        },
                        'bobot_kriteria': {'c1': 0.35},
                      },
                    },
                  ),
                );
              }
              return handler.next(options);
            },
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.1)),
                child: Scaffold(body: SpkBaDialog()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('C4 - Kerapian / Ketebalan (15%)'), findsOneWidget);
        final toggle = find.text('Pilih ciri fisik daun (BA Decision Tree)');
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pumpAndSettle();

        final evalBtn = find.text('Hitung Prediksi Mutu & Skor Fuzzy-AHP');
        await tester.ensureVisible(evalBtn);
        await tester.pumpAndSettle();
        await tester.tap(evalBtn);
        await tester.pumpAndSettle();

        expect(find.text('SPK Fuzzy-AHP: Grade A'), findsOneWidget);
        expect(find.text('Terapkan ke Karung'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PetugasShell hides AppBarProfileAction when on Profil tab',
      (tester) async {
        tester.view.physicalSize = const Size(360, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final auth = AuthProvider();
        await auth.initialize();
        auth.setTestUser(
          const UserModel(
            id: 2,
            nama: 'Petugas Sortir',
            username: 'petugas',
            role: 'petugas',
            shift: 'Shift Pagi',
          ),
        );

        auth.apiClient.dio.interceptors.insert(
          0,
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path == '/beranda') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'user': {
                          'nama': 'Petugas Sortir',
                          'role': 'petugas',
                          'shift': 'Shift Pagi',
                        },
                        'ringkasan_hari_ini': {
                          'total_nilai_pembelian': 0,
                          'total_tonase_kg': 0,
                          'jumlah_bandol': 0,
                          'estimasi_hpp_per_kg': 0,
                        },
                        'grafik_7_hari': [],
                      },
                    },
                  ),
                );
              }
              if (options.path == '/rekap-harian') {
                return handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: {
                      'status': 'success',
                      'data': {
                        'tanggal': '2026-12-25',
                        'ringkasan_hari': {
                          'total_transaksi': 0,
                          'total_berat_kotor_kg': 0,
                          'total_potongan_kg': 0,
                          'total_tonase_kg': 0,
                          'total_nilai_pembelian': 0,
                          'estimasi_hpp_per_kg': 0,
                        },
                        'per_grade': [],
                        'daftar_transaksi': [],
                      },
                    },
                  ),
                );
              }
              return handler.next(options);
            },
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(home: PetugasShell()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Rekap'));
        await tester.pumpAndSettle();
        expect(find.byType(AppBarProfileAction), findsOneWidget);

        await tester.tap(find.text('Profil'));
        await tester.pumpAndSettle();
        expect(find.byType(AppBarProfileAction), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
