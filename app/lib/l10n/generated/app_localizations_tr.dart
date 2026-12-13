// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get trackers => 'Takipler';

  @override
  String get noTrackers => 'Henüz takip yok.';

  @override
  String get addTracker => 'Takip ekle';

  @override
  String todayTotal(String amount) {
    return 'Bugün · $amount';
  }

  @override
  String get addEntry => 'Kayıt ekle';

  @override
  String addEntryFor(String tracker) {
    return '$tracker için kayıt ekle';
  }

  @override
  String get recentEntries => 'Son kayıtlar';

  @override
  String get currentTotal => 'Bugünkü toplam';

  @override
  String get dailyGoal => 'Günlük hedef';

  @override
  String get addGoal => 'Hedef ekle';

  @override
  String get goalProgress => 'Günlük hedef ilerlemesi';

  @override
  String get goalReached => 'Hedefe ulaşıldı';

  @override
  String get editGoal => 'Hedefi düzenle';

  @override
  String get removeGoal => 'Hedefi kaldır';

  @override
  String get history => 'Kayıt geçmişi';

  @override
  String get noEntries => 'Henüz kayıt yok.';

  @override
  String get entryActions => 'Kayıt seçenekleri';

  @override
  String get edit => 'Düzenle';

  @override
  String get delete => 'Sil';

  @override
  String get defaultUnit => 'adet';

  @override
  String get create => 'Oluştur';

  @override
  String get trackerName => 'Takip adı';

  @override
  String get missingName => 'Takip adını gir.';

  @override
  String get unit => 'Birim';

  @override
  String get missingUnit => 'Birimi gir.';

  @override
  String get amount => 'Değer';

  @override
  String get editEntry => 'Kaydı düzenle';

  @override
  String get confirmDelete => 'Kayıt silinsin mi?';

  @override
  String get deleteEntry => 'Kaydı sil';

  @override
  String get deleteEffect => 'Bu kayıt günlük toplamdan çıkarılacak.';

  @override
  String get dailyMinimum => 'Günlük en az';

  @override
  String get save => 'Kaydet';

  @override
  String get saving => 'Kaydediliyor…';

  @override
  String get invalidAmount =>
      'Pozitif bir değer gir (en fazla iki ondalık basamak).';

  @override
  String get removeGoalFailed => 'Hedef kaldırılamadı. Tekrar dene.';

  @override
  String get entryMissing => 'Bu kayıt başka bir oturumda silindi.';

  @override
  String get localOpenFailed => 'Yerel veriler açılamadı.';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get saveFailed => 'Yerel veri kaydedilemedi. Tekrar dene.';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get account => 'Hesap';

  @override
  String get signOut => 'Oturumu kapat';

  @override
  String get continueWithApple => 'Apple ile devam et';

  @override
  String get continueWithGoogle => 'Google ile devam et';

  @override
  String get email => 'E-posta adresi';

  @override
  String get sendSignInCode => 'Giriş kodu gönder';

  @override
  String get emailCodeHint => 'E-postandaki kodu gir.';

  @override
  String get emailCode => 'E-posta kodu';

  @override
  String get verifySignInCode => 'Kodu doğrula';

  @override
  String get resendSignInCode => 'Yeni kod gönder';

  @override
  String get waitToResendCode => 'Yeni kod istemeden önce bir dakika bekle.';

  @override
  String get changeSignInEmail => 'E-postayı değiştir';

  @override
  String get openLocalData => 'Yerel kayıtları aç';

  @override
  String get accountActionFailed =>
      'Hesap işlemi tamamlanamadı. Bilgileri kontrol edip tekrar dene.';

  @override
  String get decimalSeparator => ',';

  @override
  String get chooseTemplate => 'Şablondan seç';

  @override
  String get startWithTemplate => 'Şablonla başla';

  @override
  String get metricsSection => 'Ölçümler';

  @override
  String get addMetric => 'Ölçüm ekle';

  @override
  String get removeMetric => 'Ölçümü kaldır';

  @override
  String get metricLabel => 'Ölçüm adı';

  @override
  String get missingMetricLabel => 'Ölçüm adını gir.';

  @override
  String get metricType => 'Ölçüm tipi';

  @override
  String get requiredMetric => 'Zorunlu';

  @override
  String get categoryOptionsLabel => 'Seçenekler (virgülle ayır)';

  @override
  String get missingCategoryOptions => 'En az bir seçenek gir.';

  @override
  String get sensitiveTracker => 'Hassas / yalnızca kişisel';

  @override
  String get sensitiveBadge => 'Özel';

  @override
  String get quickIncrement => '+1 ekle';

  @override
  String quickIncrementFor(String tracker) {
    return '$tracker için +1 ekle';
  }

  @override
  String get entryDateTime => 'Kayıt zamanı';

  @override
  String get entryNote => 'Not';

  @override
  String get addNote => 'Not ekle';

  @override
  String sourceReadonly(String source) {
    return 'Kaynak: $source';
  }

  @override
  String get sourceManual => 'Manuel';

  @override
  String get sourceTimer => 'Kronometre';

  @override
  String get sourceImportCsv => 'CSV içe aktarma';

  @override
  String get sourceDevice => 'Cihaz';

  @override
  String get sourceExternal => 'Harici';

  @override
  String get archiveTracker => 'Takibi arşivle';

  @override
  String get unarchiveTracker => 'Arşivden çıkar';

  @override
  String archivedTrackers(int count) {
    return 'Arşivlenenler ($count)';
  }

  @override
  String get invalidTypedValue => 'Geçerli bir değer gir.';

  @override
  String get missingRequiredValue => 'Bu ölçüm zorunlu.';

  @override
  String get selectOption => 'Seçenek seç';

  @override
  String get selectDateTime => 'Tarih ve saat seç';

  @override
  String get clearSelection => 'Temizle';

  @override
  String get booleanYes => 'Evet';

  @override
  String get booleanNo => 'Hayır';

  @override
  String get kindNumber => 'Sayı';

  @override
  String get kindCounter => 'Sayaç';

  @override
  String get kindDuration => 'Süre (sn)';

  @override
  String get kindDistance => 'Mesafe (m)';

  @override
  String get kindMass => 'Kütle (g)';

  @override
  String get kindEnergy => 'Enerji (kcal)';

  @override
  String get kindBoolean => 'Evet / Hayır';

  @override
  String get kindCategory => 'Kategori';

  @override
  String get kindText => 'Metin';

  @override
  String get kindDatetime => 'Tarih / Saat';

  @override
  String get latestEntry => 'Son kayıt';

  @override
  String get timerTitle => 'Kronometre';

  @override
  String get timerStart => 'Başlat';

  @override
  String get timerPause => 'Duraklat';

  @override
  String get timerResume => 'Devam et';

  @override
  String get timerFinish => 'Kaydı bitir';

  @override
  String get timerDiscard => 'İptal et';

  @override
  String get timerRunning => 'Çalışıyor';

  @override
  String get timerPaused => 'Duraklatıldı';

  @override
  String get timerClockDriftWarning =>
      'Saat sapması algılandı. Süreyi onaylayın veya düzeltin.';

  @override
  String get timerReviewDuration => 'Kronometre süresini düzelt';

  @override
  String get timerDurationSeconds => 'Süre (saniye)';

  @override
  String get groups => 'Gruplar';

  @override
  String get noGroups => 'Henüz bir grubun yok.';

  @override
  String get groupsSubtitle =>
      'Ortak hobiler ve hedefler için grup kur ya da davetle katıl.';

  @override
  String get createGroup => 'Grup kur';

  @override
  String get joinWithCode => 'Davetle katıl';

  @override
  String get trySampleHobbyGroup => 'Örnek hobi grubu dene';

  @override
  String get groupName => 'Grup adı';

  @override
  String get groupDescription => 'Açıklama (isteğe bağlı)';

  @override
  String get missingGroupName => 'Grup adını gir.';

  @override
  String get copyInviteLink => 'Davet bağlantısı oluştur ve kopyala';

  @override
  String get inviteFailed => 'Davet bağlantısı kopyalanamadı.';

  @override
  String get inviteCode => 'Davet kodu';

  @override
  String get invalidInviteCode => 'Geçerli bir davet kodu bulunamadı.';

  @override
  String groupSummary(int members, int trackers) {
    return '$members üye · $trackers ortak takip';
  }

  @override
  String get roleOwner => 'Kurucu';

  @override
  String get roleAdmin => 'Yönetici';

  @override
  String get roleMember => 'Üye';

  @override
  String get sharedTrackersTab => 'Ortak Takipler';

  @override
  String get groupFeedTab => 'Akış';

  @override
  String get leaderboardTab => 'Sıralama';

  @override
  String get membersTab => 'Üyeler';

  @override
  String get addGroupTracker => 'Ortak takip ekle';

  @override
  String pooledTotal(String amount) {
    return 'Ortak toplam: $amount';
  }

  @override
  String pooledGoal(String current, String target) {
    return 'Ortak hedef: $current / $target';
  }

  @override
  String get pooledGoalOptional => 'Ortak hedef (isteğe bağlı)';

  @override
  String get joinTracker => 'Katıl';

  @override
  String get joinedTracker => 'Katıldın';

  @override
  String get addContribution => 'Katkı ekle';

  @override
  String get competitionSwitch => 'Sıralamayı aç';

  @override
  String get competitionDisabled =>
      'Bu takip için sıralama kapalı. Grup yöneticisi isterse açabilir.';

  @override
  String get leaderboardOptIn => 'Sıralamada görün';

  @override
  String get criterionTotal => 'Toplam';

  @override
  String get criterionFrequency => 'Sıklık';

  @override
  String get criterionConsistency => 'İstikrar';

  @override
  String activeDaysCount(int days) {
    return '$days gün';
  }

  @override
  String get noFeedEvents => 'Henüz paylaşılan hareket yok.';

  @override
  String get revokeShare => 'Paylaşımı geri çek';

  @override
  String get shareToGroups => 'Gruplara yansıt';

  @override
  String get leaveGroup => 'Gruptan ayrıl';

  @override
  String get ownerCannotLeave =>
      'Grupta başka üyeler varken kurucu doğrudan ayrılamaz.';

  @override
  String inviteCodeLabel(String code) {
    return 'Davet: $code';
  }

  @override
  String get navPersonal => 'Akış';

  @override
  String get readyGroupTemplates => 'Hazır grup şablonları';

  @override
  String get showMemberBreakdown => 'Üye dökümünü göster';

  @override
  String groupGoalCompletedBanner(String tracker) {
    return 'Ortak hedef tamamlandı: $tracker';
  }

  @override
  String get gentleNudge => 'Nazikçe dürt';

  @override
  String get nudgedToday => 'Bugün dürtüldü';

  @override
  String get muteNudges => 'Dürtmeleri kapat';

  @override
  String nudgeSent(String member) {
    return '$member nazikçe dürtüldü.';
  }

  @override
  String get focusModeStopwatch => 'Serbest';

  @override
  String get focusModePomodoro25 => 'Pomodoro 25 dk';

  @override
  String get focusModePomodoro50 => 'Odak 50 dk';

  @override
  String get topicTagLabel => 'Konu etiketi (isteğe bağlı)';

  @override
  String get recoveredSessionBanner => 'Yarım kalan oturum kurtarıldı';

  @override
  String get insightsTitle => 'İstatistik ve Seri';

  @override
  String currentStreakLabel(int days) {
    return 'Güncel seri: $days gün';
  }

  @override
  String longestStreakLabel(int days) {
    return 'En uzun seri: $days gün';
  }

  @override
  String personalRecordLabel(String value) {
    return 'Kişisel rekor: $value';
  }

  @override
  String productiveDayLabel(String day, String avg) {
    return 'En verimli gün: $day (ort. $avg)';
  }

  @override
  String get last28DaysLabel => 'Son 28 gün';

  @override
  String get weekdayMon => 'Pazartesi';

  @override
  String get weekdayTue => 'Salı';

  @override
  String get weekdayWed => 'Çarşamba';

  @override
  String get weekdayThu => 'Perşembe';

  @override
  String get weekdayFri => 'Cuma';

  @override
  String get weekdaySat => 'Cumartesi';

  @override
  String get weekdaySun => 'Pazar';

  @override
  String milestoneBadgeDays(int days) {
    return '$days gün rozeti';
  }

  @override
  String get challengesTab => 'Challenge';

  @override
  String get createChallenge => 'Challenge oluştur';

  @override
  String get challengeTitleLabel => 'Challenge adı';

  @override
  String get challengeTargetLabel => 'Hedef toplam';

  @override
  String get challengeTimerOnly => 'Yalnız zamanlayıcı kayıtları';

  @override
  String get challengeShowRanking =>
      'Sıralama göster (kapalıysa Tamamlayanlar)';

  @override
  String get challengeFinishersMode => 'Tamamlayanlar listesi';

  @override
  String get challengeCompletedBadge => 'Tamamladı';

  @override
  String get challengeUnderReview => 'İncelemede';

  @override
  String get joinChallenge => 'Katıl';

  @override
  String get leaveChallenge => 'Ayrıl';

  @override
  String get noChallenges => 'Henüz challenge yok.';

  @override
  String get sendQuickCheer => 'Teşvik gönder';

  @override
  String get cheerGreatGoing => 'Harika gidiyorsun!';

  @override
  String get cheerStudyTogether => 'Birlikte çalışalım mı?';

  @override
  String get cheerKeepItUp => 'Böyle devam!';

  @override
  String get memberActions => 'Üye işlemleri';

  @override
  String get blockMember => 'Engelle';

  @override
  String get unblockMember => 'Engeli kaldır';

  @override
  String get blockedBadge => 'Engellendi';

  @override
  String get reportMember => 'Şikâyet et';

  @override
  String get reportSubmitted =>
      'Şikâyet kaydedildi. Kimliğin karşı tarafla paylaşılmaz.';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonSuspicious => 'Şüpheli kayıt';

  @override
  String get reportReasonHarassment => 'Taciz';

  @override
  String get insightsTab => 'İstatistik';

  @override
  String get settingsDataTab => 'Profil';

  @override
  String get themeModeLabel => 'Tema görünümü';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get exportDataTitle => 'Kişisel Veri Dışa Aktarma';

  @override
  String get exportDataSubtitle =>
      'Verilerin her zaman açık biçimde çıkarılabilir; ödeme duvarı yoktur.';

  @override
  String get exportJson => 'JSON hazırla';

  @override
  String get exportCsv => 'CSV hazırla';

  @override
  String get copiedToClipboard => 'Panoya kopyalandı';

  @override
  String get copyLabel => 'Kopyala';

  @override
  String get syncStatusTitle => 'Eşitleme Durumu';

  @override
  String get syncNow => 'Şimdi eşitle';

  @override
  String get syncIdle => 'Güncel';

  @override
  String get syncSyncing => 'Eşitleniyor...';

  @override
  String get syncOfflineLocal => 'Yalnız yerel mod';

  @override
  String syncConflictsCount(int count) {
    return '$count çakışma bekliyor';
  }

  @override
  String get resolveConflicts => 'Çakışmaları çöz';

  @override
  String get keepLocal => 'Yereli koru';

  @override
  String get acceptServer => 'Sunucuyu kabul et';

  @override
  String get deleteAccountTitle => 'Hesap ve Veri Silme';

  @override
  String get deleteAccountOwnerBlocked =>
      'Kurucusu olduğun grupta başka üyeler varken sahipliği devretmeden hesabını silemezsin.';

  @override
  String get deleteAccountConfirm => 'Verileri sil';

  @override
  String get deleteAccountConfirmMessage =>
      'Tüm yerel takip ve kayıtların temizlenecek. Devam etmek istiyor musun?';

  @override
  String get unitSystemLabel => 'Birim Sistemi';

  @override
  String get unitMetric => 'Metrik (km / kg)';

  @override
  String get unitImperial => 'İmperyal (mi / lb)';

  @override
  String get shareCardButton => 'Başarı kartı paylaş';

  @override
  String get shareCardTitle => 'Paylaşılabilir Kart Önizleme';

  @override
  String get shareCardIncludeStreak => 'Güncel seriyi göster';

  @override
  String get shareCardIncludeActiveDays =>
      'Son 28 gün aktif gün sayısını göster';

  @override
  String get shareCardIncludeRecord => 'Kişisel rekoru göster';

  @override
  String get shareCardIrreversibleWarning =>
      'Paylaştıktan sonra uygulama bu görseli silemez.';

  @override
  String get shareCardCopyAction => 'Kart özetini kopyala';

  @override
  String get seasonSummaryTitle => 'Sezon Özeti (28 Gün)';

  @override
  String seasonSummaryBody(int entries, int members) {
    return '$entries katkı · $members aktif üye';
  }

  @override
  String seasonMostConsistent(String member) {
    return 'En istikrarlı: $member';
  }

  @override
  String seasonRecordDay(String day, int count) {
    return 'Rekor gün: $day ($count katkı)';
  }

  @override
  String get shareGroupTemplate => 'Grup şablonunu paylaş';

  @override
  String get templateCodeCopied => 'Şablon kodu panoya kopyalandı';

  @override
  String get importGroupTemplate => 'Şablon koduyla kur';

  @override
  String get templateCodeLabel => 'Şablon kodu';

  @override
  String get invalidTemplateCode => 'Geçersiz şablon kodu';

  @override
  String paceProjectionLabel(String projected, int percent) {
    return 'Bu hızla ay sonu tahmini: $projected (hedefin %$percent\'i)';
  }

  @override
  String get promoteToAdmin => 'Yönetici yap';

  @override
  String get demoteToMember => 'Üye yap';

  @override
  String get transferOwnership => 'Sahipliği devret';

  @override
  String ownershipTransferred(String member) {
    return 'Grup sahipliği $member üyesine devredildi.';
  }

  @override
  String invitePreviewLabel(String group, int members) {
    return 'Grup önizlemesi: $group ($members üye)';
  }

  @override
  String get notificationsTitle => 'Bildirim Tercihleri';

  @override
  String get notifWeeklyDigest => 'Haftalık grup özeti';

  @override
  String get notifGentleNudges => 'Nazik dürtmeler';

  @override
  String get notifChallengeUpdates => 'Challenge güncellemeleri';

  @override
  String get legacyClaimTitle => 'Yerel Kayıtları Hesaba Taşı';

  @override
  String legacyClaimBody(int trackers, int entries) {
    return '$trackers takip ve $entries kayıt hesabına taşınacak. Hiçbiri otomatik olarak gruplarla paylaşılmaz.';
  }

  @override
  String get legacyClaimConfirm => 'Kayıtları sahiplen';

  @override
  String get legacyClaimLater => 'Sonra';

  @override
  String get advancedGoalTitle => 'Dönem Hedefi ve Dinlenme Jokeri';

  @override
  String get configureAdvancedGoal => 'Gelişmiş hedef ayarla';

  @override
  String get clearAdvancedGoal => 'Dönem hedefini kaldır';

  @override
  String get goalPeriodDay => 'Günlük';

  @override
  String get goalPeriodWeek => 'Haftalık';

  @override
  String get goalPeriodMonth => 'Aylık';

  @override
  String get goalCompGte => 'En az (≥)';

  @override
  String get goalCompLte => 'En fazla (≤)';

  @override
  String get goalCompBetween => 'Aralık (a–b)';

  @override
  String get goalCompEq => 'Tam (=)';

  @override
  String get goalTargetLabel => 'Hedef değer';

  @override
  String get goalUpperTargetLabel => 'Üst sınır';

  @override
  String get goalFrequencyDaysLabel => 'Haftalık hedef gün (1–7, opsiyonel)';

  @override
  String get goalStatusNoData => 'Veri yok';

  @override
  String get goalStatusInProgress => 'Devam ediyor';

  @override
  String get goalStatusCompleted => 'Tamamlandı';

  @override
  String get goalStatusFailed => 'Aşıldı / eksik';

  @override
  String goalFrequencyProgress(int active, int target) {
    return '$active/$target gün';
  }

  @override
  String get restDayTitle => 'Dinlenme Jokeri';

  @override
  String get markTodayRestDay => 'Bugünü dinlenme günü say';

  @override
  String get unmarkTodayRestDay => 'Bugün dinlenme günü';

  @override
  String restDaysRemaining(int remaining) {
    return 'Bu ay kalan dinlenme jokeri: $remaining/2';
  }

  @override
  String get restDayLimitReached =>
      'Bu ay en fazla 2 dinlenme jokeri kullanılabilir.';

  @override
  String get scheduleAndChecklistTitle => 'Tekrar, Hatırlatıcı ve Checklist';

  @override
  String get scheduleOff => 'Kapalı';

  @override
  String get scheduleDaily => 'Her gün';

  @override
  String get scheduleWeekdays => 'Hafta içi';

  @override
  String get scheduleWeekly => 'Haftalık';

  @override
  String nextDueLabel(String date) {
    return 'Sıradaki: $date';
  }

  @override
  String get reminderUnavailable =>
      'Cihaz bildirimi ayarlanamadı. Hatırlatıcıyı uygulamada görebilirsin.';

  @override
  String get remoteEntry => 'Kayıt paylaştı';

  @override
  String get remoteGoal => 'Grup hedefine ulaşıldı';

  @override
  String get remoteStreak => 'Seri dönüm noktası';

  @override
  String get remoteSeason => 'Sezon özeti';

  @override
  String get localReminderToggle => 'Yerel hatırlatıcı';

  @override
  String reminderTimeLabel(String time) {
    return 'Hatırlatıcı: $time';
  }

  @override
  String get checklistTitle => 'Alt adımlar (Checklist)';

  @override
  String get addChecklistItemHint => 'Adım ekle...';

  @override
  String get addChecklistItemAction => 'Adım ekle';

  @override
  String checklistProgressLabel(int done, int total) {
    return '$done/$total tamamlandı';
  }

  @override
  String get importCsvAction => 'CSV İçe Aktar';

  @override
  String get importCsvTitle => 'CSV İçe Aktarma (Önizlemeli)';

  @override
  String get importCsvHint => 'tracker_name,recorded_at_utc,value,unit,note';

  @override
  String get importCsvPreviewAction => 'Önizle';

  @override
  String get importCsvConfirmAction => 'İçe aktarımı onayla';

  @override
  String importCsvSummary(int valid, int skipped) {
    return '$valid geçerli satır · $skipped atlanan · 0 otomatik paylaşım';
  }

  @override
  String importCsvCompleted(int count) {
    return '$count kayıt içe aktarıldı';
  }

  @override
  String get legacyClaimCardTitle => 'Yerel Kayıtları Hesaba Bağla';

  @override
  String get legacyClaimAction => 'Taşıma önizlemesini aç';

  @override
  String get legacyClaimDone =>
      'Yerel kayıtlar yalnızca kişisel alanda tutuldu.';

  @override
  String get onboardingTitle1 => 'Hobilerini ve hedeflerini takip et';

  @override
  String get onboardingBody1 =>
      'Sayaç, süre, mesafe ve çok metrikli takiplerle günlük veya dönemsel ilerlemeni kaydet. İnternet olmadan da çalışır.';

  @override
  String get onboardingTitle2 => 'İsteğe bağlı hedefler ve kronometre';

  @override
  String get onboardingBody2 =>
      'Haftalık gün hedefleri, Pomodoro zamanlayıcı ve dinlenme jokerleriyle baskı hissetmeden devam et.';

  @override
  String get onboardingTitle3 => 'Ortak hobiler için kapalı gruplar';

  @override
  String get onboardingBody3 =>
      'Yalnızca seçtiğin kayıtları grupla paylaş. Hassas takipler ve notlar her zaman kişisel kalır.';

  @override
  String onboardingPageIndicator(int current, int total) {
    return 'Sayfa $current / $total';
  }

  @override
  String get onboardingNext => 'İleri';

  @override
  String get onboardingSkip => 'Atla';

  @override
  String get onboardingStart => 'Başla';

  @override
  String get replayOnboarding => 'Tanıtım turunu aç';

  @override
  String get notificationsInboxTitle => 'Bildirim Kutusu';

  @override
  String get notificationsInboxEmpty => 'Henüz bildirim yok.';

  @override
  String get notificationsMarkAllRead => 'Tümünü okundu yap';

  @override
  String notificationsUnreadBadge(int count) {
    return '$count okunmamış';
  }

  @override
  String get notifUnreadLabel => 'Okunmamış';

  @override
  String get notifCategoryAll => 'Tümü';

  @override
  String get notifCategoryGroup => 'Grup';

  @override
  String get notifCategoryChallenge => 'Challenge';

  @override
  String get notifCategorySystem => 'Sistem';

  @override
  String get languageLabel => 'Uygulama Dili';

  @override
  String get languageSystem => 'Sistem';

  @override
  String get languageTr => 'Türkçe';

  @override
  String get languageEn => 'English';

  @override
  String get weekStartLabel => 'Hafta Başlangıcı';

  @override
  String get weekStartMonday => 'Pazartesi';

  @override
  String get weekStartSunday => 'Pazar';

  @override
  String get blockedUsersTitle => 'Engellenen Üyeler';

  @override
  String get noBlockedUsers => 'Engellenmiş üye yok.';

  @override
  String get reorderTrackersTitle => 'Takip Sıralaması';

  @override
  String get reorderTrackersTooltip => 'Takipleri sırala';

  @override
  String get moveUpTooltip => 'Yukarı taşı';

  @override
  String get moveDownTooltip => 'Aşağı taşı';

  @override
  String get derivedSummaryTitle => 'Türetilmiş Özet';

  @override
  String get leaderboardTimerOnly => 'Yalnız doğrulanmış zamanlayıcı';

  @override
  String get weeklyHighlightsTitle => 'Haftanın Enleri';

  @override
  String weeklyHighlightsTie(String winners, String total) {
    return '$winners (Eşitlik · $total)';
  }

  @override
  String weeklyHighlightsWinner(String winner, String total) {
    return '$winner · $total';
  }

  @override
  String get groupEventsTitle => 'Grup Etkinlikleri';

  @override
  String get createEventAction => 'Etkinlik oluştur';

  @override
  String get eventTitleLabel => 'Etkinlik adı';

  @override
  String get eventDescriptionLabel => 'Açıklama (isteğe bağlı)';

  @override
  String get noGroupEvents => 'Henüz etkinlik yok.';

  @override
  String get eventRsvpGoing => 'Katılıyorum';

  @override
  String get eventRsvpJoin => 'Katıl';

  @override
  String eventAttendeesCount(int count) {
    return '$count katılımcı';
  }

  @override
  String get eventCancelledBadge => 'İptal edildi';

  @override
  String get cancelEventAction => 'Etkinliği iptal et';

  @override
  String get leaveGroupConfirmTitle => 'Gruptan ayrıl';

  @override
  String get leaveGroupRemoveContributions =>
      'Katkılarımı gruptan kaldır (önerilen)';

  @override
  String get leaveGroupKeepAnonymous => 'Katkılarımı anonim toplamda bırak';

  @override
  String get pendingSyncBanner =>
      'Bu cihazda kaydedildi. Senkronizasyon bekliyor.';

  @override
  String get maintenanceBanner =>
      'Sunucu bakımda. Yerel kayıt çalışmaya devam ediyor.';

  @override
  String get updateRequiredBanner =>
      'Devam eden bulut eşitlemesi için uygulamayı güncelleyin.';

  @override
  String get savePngAction => 'PNG olarak kaydet';

  @override
  String pngSavedMessage(String path) {
    return 'Kart PNG dosyası kaydedildi: $path';
  }

  @override
  String exportSavedMessage(String path) {
    return 'Dışa aktarma dosyası kaydedildi: $path';
  }

  @override
  String get saveFileAction => 'Dosya olarak kaydet';

  @override
  String get chartPeriod7d => '7g';

  @override
  String get chartPeriod30d => '30g';

  @override
  String get chartPeriod90d => '90g';

  @override
  String get viewModeChart => 'Grafik';

  @override
  String get viewModeTable => 'Veri tablosu';

  @override
  String get monthCalendarTitle => 'Ay Takvimi';

  @override
  String get noDataLabel => 'Veri yok';

  @override
  String get entryDetailTitle => 'Kayıt Detayı';

  @override
  String get entryValuesHeading => 'Ölçümler';

  @override
  String get entrySourceHeading => 'Kaynak';

  @override
  String get quickEntryTitle => 'Hızlı Kayıt';

  @override
  String get quickEntrySelectTracker => 'Takip seç';

  @override
  String get quickEntrySave => 'Kaydet';

  @override
  String get quickEntrySaved => 'Hızlı kayıt eklendi';

  @override
  String get profileConsentTitle => 'Profil, Rıza & Destek';

  @override
  String get profileConsentSubtitle =>
      'Görünen ad, zaman dilimi, KVKK rızaları ve sorun bildirimi';

  @override
  String get profileDisplayNameLabel => 'Görünen ad';

  @override
  String get profileTimezoneLabel => 'Zaman dilimi (IANA)';

  @override
  String get consentKvkkCore => 'Temel hizmet ve veri işleme aydınlatması';

  @override
  String get consentAnalytics =>
      'Anonimleştirilmiş ürün analitiği (isteğe bağlı)';

  @override
  String get consentGroupProjection =>
      'Seçtiğim gruplarda izinli özet paylaşımı';

  @override
  String get consentExternalShare => 'Dış paylaşım kartı oluşturma rızası';

  @override
  String get saveProfileAndConsent => 'Profil ve rızaları kaydet';

  @override
  String get profileConsentSaved => 'Profil ve rızalar kaydedildi';

  @override
  String get supportSectionTitle => 'Uygulama İçi Destek / Sorun Bildir';

  @override
  String get supportMessageHint =>
      'Yaşadığın sorunu kısaca açıkla (kişisel ölçüm ekleme)';

  @override
  String get supportSendAction => 'Desteğe bildir';

  @override
  String get supportSentMessage =>
      'Destek talebin yerel hata günlüğü olmadan alındı.';

  @override
  String get discardDraftTitle => 'Taslağı sil?';

  @override
  String get discardDraftMessage =>
      'Kaydedilmemiş değişikliklerin silinsin mi?';

  @override
  String get discardDraftAction => 'Taslağı sil';

  @override
  String get stayInEditorAction => 'Kal';

  @override
  String get quickEntryTooltip => 'Hızlı kayıt';

  @override
  String get addTrackerSheetTitle => 'Ne saymak istiyorsun?';

  @override
  String get customTemplateLabel => 'Özel';

  @override
  String get changeTemplateAction => 'Değiştir';

  @override
  String get trackerNamePlaceholder => 'örn. Sabah koşusu';

  @override
  String get onlyVisibleToMe => 'Sadece bana görünür';

  @override
  String get customizeMetricsLabel => 'Metrikleri özelleştir';

  @override
  String get logAction => 'Kaydet';

  @override
  String get addOptionalNote => 'Not ekle';

  @override
  String get editedTag => 'Düzenlendi';

  @override
  String get noGroupContributions =>
      'Bu kayıt henüz hiçbir grupla paylaşılmadı.';

  @override
  String get revokeShareAction => 'Paylaşımı kaldır';

  @override
  String homeSummaryCounts(int trackers, int entries) {
    return '$trackers takip · bugün $entries kayıt';
  }

  @override
  String membersCountLabel(int count) {
    return '$count üye';
  }

  @override
  String get emptyHeroTitle => 'İlk sayacını başlat';

  @override
  String get emptyHeroSubtitle => 'Bir şablon seç, saniyeler içinde kaydet.';

  @override
  String get heatmapNoDataLegend => '–: veri yok';

  @override
  String get heatmapZeroLegend => '0: sıfır kayıt';

  @override
  String get quickLogPrompt => 'Bugün ne saydın?';

  @override
  String get inviteFriendsCta => 'Arkadaş davet et';

  @override
  String get privateBadge => 'Private';

  @override
  String get proBadge => 'Pro';

  @override
  String get profileSettingsTitle => 'Ayarlar ve Veri';

  @override
  String get crewSectionLabel => 'Ekip';

  @override
  String get seeAllAction => 'Tümünü gör';

  @override
  String get rawEntriesStayPrivate => 'Ham kayıtlar gizli kalır';

  @override
  String get youLabel => 'Sen';

  @override
  String get logItAction => 'Kayıt gir';

  @override
  String get todayStripTitle => 'Bugün';

  @override
  String get cheerBackAction => 'Alkışla';

  @override
  String get personalFeedGroup => 'Kişisel';

  @override
  String loggedActivity(String actor, String activity) {
    return '$actor $activity kaydetti';
  }
}
