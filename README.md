# 🎤 HMS ຊ້ອມສຽງ — ແອັບຝຶກຊ້ອມສຽງປະຈຳວັນ ວົງ Hmong Mountains Song

ແອັບ Mobile (Android + iOS) ສຳລັບສະມາຊິກວົງ HMS. ແຕ່ລະຄົນມີບັນຊີຂອງຕົນເອງ, ຊ້ອມຕາມຄລິບ YouTube ທຸກມື້, ມີ Streak 🔥, ຄະແນນ ⭐, Badge 🏅 ແລະ ການແຈ້ງເຕືອນແບບ Duolingo.

---

## 📦 ໃນໂຟນເດີນີ້ມີຫຍັງ

```
hms_practice/
├── README.md                      ← ຄູ່ມືນີ້
├── supabase/
│   ├── migrations/
│   │   ├── 001_schema.sql         ← ຖານຂໍ້ມູນ + ລະບົບ Streak/ຄະແນນ/ແຈ້ງເຕືອນ ທັງໝົດ
│   │   └── 002_cron.sql           ← ຕັ້ງໃຫ້ສົ່ງແຈ້ງເຕືອນອັດຕະໂນມັດທຸກ 5 ນາທີ
│   └── functions/
│       ├── send-push/             ← ສົ່ງ Push Notification ຜ່ານ Firebase
│       ├── admin-users/           ← Admin ເພີ່ມ/ລຶບ/ຣີເຊັດລະຫັດ ສະມາຊິກ
│       └── _shared/fcm.ts
└── app/                           ← ແອັບ Flutter
    ├── pubspec.yaml
    ├── tools/setup_android.py     ← ຕັ້ງຄ່າ Android ອັດຕະໂນມັດ
    └── lib/
        ├── main.dart, config.dart, theme.dart, models.dart
        ├── services/  (api.dart, push.dart)
        ├── widgets/   (heatmap, ກາຟ, avatar)
        └── screens/   (login, ໜ້າຫຼັກ, ຊ້ອມ, ສະຫຼອງ, ທີມ, Profile, ຕັ້ງຄ່າ, admin/*)
```

## ✨ Feature ທີ່ມີແລ້ວ

| Feature | ລາຍລະອຽດ |
|---|---|
| 🔐 ບັນຊີແຕ່ລະຄົນ | Login ດ້ວຍ **ຊື່ຜູ້ໃຊ້ + ລະຫັດຜ່ານ** (ບໍ່ຕ້ອງມີອີເມວ). Admin ເປັນຄົນສ້າງບັນຊີໃຫ້ |
| 🎬 Daily Practice | ຫຼິ້ນຄລິບ YouTube ໃນແອັບ, ນັບ**ເວລາທີ່ເບິ່ງແທ້** (ລາກຂ້າມ ຫຼື ເລັ່ງຄວາມໄວ ບໍ່ນັບ), ຕ້ອງຄົບ 90% ຈຶ່ງກົດ "ສຳເລັດ" ໄດ້, ໜ້າຈໍບໍ່ດັບລະຫວ່າງຊ້ອມ |
| 📅 ຊຸດຄລິບປະຈຳມື້ | Admin ກຳນົດລ່ວງໜ້າໄດ້ (ຫຼາຍຄລິບ/ມື້) ຫຼື ໃຫ້ລະບົບ**ສຸ່ມ 1 ຄລິບຕໍ່ໝວດ** (ວອມ → ຫາຍໃຈ → Scale) — ທຸກຄົນໄດ້ຊຸດດຽວກັນ |
| 🔥 Streak + 🧊 Freeze | ນັບມື້ຕິດຕໍ່ກັນ. ຖ້າລືມ 1 ມື້ ລະບົບໃຊ້ Freeze ໃຫ້ອັດຕະໂນມັດ (2 ຄັ້ງ/ເດືອນ, ປັບໄດ້) |
| ⭐ ຄະແນນ + 🏅 Badge | 10 ຄະແນນ/ຄັ້ງ + ໂບນັດທຸກ 7 ມື້. Badge 12 ອັນ (3, 7, 14, 30, 60, 100, 365 ມື້ / 1, 10, 50, 100, 200 ຄັ້ງ) |
| 🎉 ໜ້າສະຫຼອງ | Confetti, Streak, ຄະແນນ, ຄຳຊົມ, Badge ໃໝ່ + ບັນທຶກອາລົມ/ສຸຂະພາບສຽງ |
| 👥 Dashboard ທີມ | ໃຜຊ້ອມແລ້ວ/ຍັງ ມື້ນີ້, ອັດຕາຊ້ອມທີມອາທິດນີ້ %, Leaderboard ອາທິດ/ເດືອນ |
| 👏 Team Cheer | ສົ່ງອີໂມຈິໃຫ້ກຳລັງໃຈໝູ່ທີ່ຊ້ອມແລ້ວ → ໝູ່ໄດ້ຮັບແຈ້ງເຕືອນ |
| 📊 My Progress | Heatmap ແບບ GitHub, ກາຟມື້ຊ້ອມຕໍ່ອາທິດ, ປະຫວັດ + ບັນທຶກ |
| 🔔 ແຈ້ງເຕືອນ | ເຕືອນປະຈຳວັນ, **Streak ໃກ້ຫາຍ** (21:00), Freeze ຖືກໃຊ້, Streak ຂາດ (ໃຫ້ກຳລັງໃຈ), Cheer, ແຈ້ງ Admin ເມື່ອມີຄົນຂາດ 3 ມື້. ແຕ່ລະຄົນຕັ້ງເວລາເອງໄດ້ |
| 🛠️ Admin Panel | ຈັດການຄລິບ (ກວດຄວາມຍາວອັດຕະໂນມັດ), ຕາຕະລາງ 28 ມື້, ສະມາຊິກ, ລາຍງານ + Export Excel, ຕັ້ງຄ່າວົງ |
| 🛡️ ຄວາມປອດໄພ | ມື້/ເວລາ ຄິດໄລ່ຢູ່ Server ຕາມເວລາລາວ (ປ່ຽນໂມງມືຖືໂກງບໍ່ໄດ້), ສະມາຊິກປ່ຽນ role ເອງບໍ່ໄດ້, ບັນທຶກສ່ວນຕົວເຫັນສະເພາະເຈົ້າຂອງ + Admin |

---

## 🧰 ສິ່ງທີ່ຕ້ອງກຽມ

| ສິ່ງທີ່ຕ້ອງມີ | ລາຄາ |
|---|---|
| ຄອມພິວເຕີ (Windows / Mac) ທີ່ຕິດຕັ້ງ [Flutter SDK](https://docs.flutter.dev/get-started/install) + Android Studio | ຟຣີ |
| ບັນຊີ [Supabase](https://supabase.com) (ຖານຂໍ້ມູນ) | ຟຣີ (ພໍສຳລັບວົງ) |
| ບັນຊີ [Firebase](https://console.firebase.google.com) (ແຈ້ງເຕືອນ) — ໃຊ້ Gmail | ຟຣີ |
| Node.js (ສຳລັບ Supabase CLI ແລະ Firebase CLI) | ຟຣີ |
| **ສຳລັບ iPhone ເທົ່ານັ້ນ:** ຄອມ Mac + Xcode + Apple Developer Account | $99/ປີ |

> 💡 ຖ້າເລີ່ມຕົ້ນ ແນະນຳເຮັດ **Android ກ່ອນ** — ສົ່ງໄຟລ໌ APK ໃຫ້ສະມາຊິກຕິດຕັ້ງໄດ້ເລີຍ ບໍ່ມີຄ່າໃຊ້ຈ່າຍ.

---

## ຂັ້ນຕອນທີ 1 — ສ້າງຖານຂໍ້ມູນ Supabase

1. ເຂົ້າ [supabase.com](https://supabase.com) → **New project**
   - Region: **Southeast Asia (Singapore)** (ໃກ້ລາວທີ່ສຸດ ໄວທີ່ສຸດ)
   - ຈົດ Database password ໄວ້
2. ໄປທີ່ **SQL Editor** → **New query** → ເປີດໄຟລ໌ `supabase/migrations/001_schema.sql` ກັອບປີທັງໝົດມາວາງ → ກົດ **Run**
   (ຕ້ອງຂຶ້ນ "Success. No rows returned")
3. ປິດການສະໝັກເອງ (ໃຫ້ມີແຕ່ Admin ສ້າງບັນຊີ):
   **Authentication → Sign In / Providers** → ປິດ **"Allow new users to sign up"** → Save
4. ຈົດຄ່າ 3 ອັນນີ້ໄວ້ (**Project Settings → API**):
   - `Project URL` ເຊັ່ນ `https://abcdxyz.supabase.co` (ລະຫັດ `abcdxyz` ຄື **Project Ref**)
   - `anon public` key
   - (ຢ່າເອົາ `service_role` key ໃສ່ໃນແອັບເດັດຂາດ)

## ຂັ້ນຕອນທີ 2 — ສ້າງບັນຊີ Admin ຄົນທຳອິດ

1. **Authentication → Users → Add user → Create new user**
   - Email: `admin@hms.local` (ຫຼື `ຊື່ທີ່ຕ້ອງການ@hms.local`)
   - Password: ລະຫັດຂອງເຈົ້າ
   - ໝາຍ ✅ **Auto Confirm User**
2. ໄປ **SQL Editor** ແລ້ວ Run:
   ```sql
   update public.profiles set role = 'admin', display_name = 'ຫົວໜ້າວົງ' where username = 'admin';
   ```
3. ຕໍ່ໄປ Login ໃນແອັບດ້ວຍຊື່ຜູ້ໃຊ້ `admin` + ລະຫັດຜ່ານນັ້ນ. ສະມາຊິກຄົນອື່ນ Admin ເພີ່ມຈາກໃນແອັບໄດ້ເລີຍ.

## ຂັ້ນຕອນທີ 3 — ສ້າງໂປຣເຈັກ Firebase (ສຳລັບແຈ້ງເຕືອນ)

1. ເຂົ້າ [console.firebase.google.com](https://console.firebase.google.com) → **Add project** (ຊື່ເຊັ່ນ `hms-practice`), ບໍ່ຕ້ອງເປີດ Analytics ກໍໄດ້
2. **Project settings (⚙️) → Service accounts → Generate new private key** → ໄດ້ໄຟລ໌ `.json` → ເກັບໄວ້ໃຫ້ດີ (ຫ້າມແຈກຢາຍ)
3. ການເພີ່ມແອັບ Android/iOS ເຂົ້າ Firebase ຈະເຮັດອັດຕະໂນມັດໃນຂັ້ນຕອນທີ 6

## ຂັ້ນຕອນທີ 4 — Deploy Edge Functions

**4.1 ຕັ້ງ Secrets** — Supabase Dashboard → **Edge Functions → Secrets** → ເພີ່ມ:

| Name | Value |
|---|---|
| `CRON_SECRET` | ລະຫັດຍາວໆທີ່ຕັ້ງເອງ (ຈົດໄວ້ ໃຊ້ໃນຂັ້ນຕອນທີ 5) |
| `MEMBER_EMAIL_DOMAIN` | `hms.local` |
| `FCM_SERVICE_ACCOUNT` | ເນື້ອໃນໄຟລ໌ Firebase `.json` ທັງໝົດ (ເປີດດ້ວຍ Notepad → Ctrl+A → Ctrl+C → ວາງ) |

**4.2 Deploy** — ເປີດ Terminal ໃນໂຟນເດີ `hms_practice` (ໃຊ້ `npx` ບໍ່ຕ້ອງຕິດຕັ້ງ CLI):

```bash
npx supabase@latest login
npx supabase@latest init            # ຖ້າຖາມ VS Code/Deno settings ຕອບ N
npx supabase@latest functions deploy send-push --no-verify-jwt --project-ref YOUR_PROJECT_REF
npx supabase@latest functions deploy admin-users --project-ref YOUR_PROJECT_REF
```

> ⚠️ ຢ່າເກັບໄຟລ໌ Firebase `.json` ໄວ້ໃນໂຟນເດີ `hms_practice`

## ຂັ້ນຕອນທີ 5 — ເປີດການສົ່ງແຈ້ງເຕືອນອັດຕະໂນມັດ

1. ເປີດ `supabase/migrations/002_cron.sql` → ແກ້ `YOUR_PROJECT_REF` ແລະ `YOUR_CRON_SECRET` (ໃຫ້ກົງກັບຂັ້ນຕອນທີ 4)
2. ກັອບປີໄປ Run ໃນ **SQL Editor**
3. ກວດເບິ່ງ (ຫຼັງ 5-10 ນາທີ):
   ```sql
   select id, status_code, content from net._http_response order by id desc limit 5;
   ```
   ຕ້ອງເຫັນ `status_code = 200`

## ຂັ້ນຕອນທີ 6 — ຕັ້ງຄ່າແອັບ Flutter

```bash
cd app

# 1) ສ້າງໄຟລ໌ Android/iOS (ໄຟລ໌ lib/ ແລະ pubspec.yaml ທີ່ມີຢູ່ແລ້ວຈະບໍ່ຖືກຂຽນທັບ)
flutter create --org la.hms --project-name hms_practice --platforms android,ios .
rm test/widget_test.dart           # Windows: del test\widget_test.dart

# 2) ຕັ້ງຄ່າ Android ອັດຕະໂນມັດ (ສິດ, minSdk 23, desugaring, channel ແຈ້ງເຕືອນ)
python3 tools/setup_android.py     # Windows: python tools\setup_android.py
```

3) ແກ້ໄຟລ໌ `lib/config.dart` — ໃສ່ `Project URL` ແລະ `anon key` ຈາກຂັ້ນຕອນທີ 1

4) ເຊື່ອມ Firebase (ຈະສ້າງ `lib/firebase_options.dart` ແລະ ລົງທະບຽນແອັບໃຫ້ອັດຕະໂນມັດ):
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=YOUR_FIREBASE_PROJECT_ID --platforms=android,ios
```

5) ທົດລອງ (ສຽບມືຖື Android ທີ່ເປີດ USB debugging):
```bash
flutter pub get
flutter run
```

## ຂັ້ນຕອນທີ 7 — ແຈກແອັບໃຫ້ສະມາຊິກ

### Android (ງ່າຍທີ່ສຸດ — ຟຣີ)
```bash
flutter build apk --release
```
ໄດ້ໄຟລ໌ `build/app/outputs/flutter-apk/app-release.apk` → ສົ່ງໃຫ້ສະມາຊິກທາງ WhatsApp / Telegram / LINE → ເປີດໄຟລ໌ → ອະນຸຍາດ "ຕິດຕັ້ງຈາກແຫຼ່ງທີ່ບໍ່ຮູ້ຈັກ" → ຕິດຕັ້ງ.

> ສຳລັບ Google Play (ອັບເດດອັດຕະໂນມັດ, $25 ຈ່າຍຄັ້ງດຽວ): ຕ້ອງສ້າງ keystore ແລະ ໃຊ້ Internal testing — ເບິ່ງ [ຄູ່ມື Flutter](https://docs.flutter.dev/deployment/android)

### iPhone (ຕ້ອງມີ Mac + Apple Developer $99/ປີ)
1. ແກ້ `ios/Podfile` ແຖວ `platform :ios` ເປັນ `platform :ios, '13.0'`
2. ເປີດ `ios/Runner.xcworkspace` ດ້ວຍ Xcode → **Runner → Signing & Capabilities**:
   - ເລືອກ Team ຂອງເຈົ້າ
   - **+ Capability → Push Notifications**
   - **+ Capability → Background Modes** → ໝາຍ ✅ **Remote notifications**
3. ສ້າງ APNs Key: [developer.apple.com](https://developer.apple.com/account/resources/authkeys/list) → Keys → **+** → ໝາຍ Apple Push Notifications service → ດາວໂຫຼດໄຟລ໌ `.p8`
4. Firebase Console → Project settings → **Cloud Messaging → Apple app configuration** → ອັບໂຫຼດ `.p8` (ໃສ່ Key ID ແລະ Team ID)
5. `flutter build ipa` → ອັບຂຶ້ນ **TestFlight** → ເຊີນສະມາຊິກດ້ວຍອີເມວ Apple ID ຂອງລາວ

---

## 👑 ວິທີໃຊ້ສຳລັບ Admin (ຄັ້ງທຳອິດ)

1. Login ດ້ວຍບັນຊີ Admin → ແຖບ **Admin**
2. **🎬 ຄລິບຝຶກ** → ເພີ່ມຄລິບ: ວາງລິ້ງ YouTube → ກົດ ▶ ເບິ່ງຕົວຢ່າງ (ລະບົບຈະກວດຄວາມຍາວໃຫ້) → ເລືອກໝວດ → ບັນທຶກ.
   ແນະນຳໃຫ້ມີຢ່າງໜ້ອຍ 2-3 ຄລິບ ໃນໝວດ ວອມສຽງ, ຫາຍໃຈ, Scale
3. **📅 ຕາຕະລາງ** → ກຳນົດຄລິບແຕ່ລະມື້ (ຫຼື ປ່ອຍໃຫ້ສຸ່ມອັດຕະໂນມັດ). ມີປຸ່ມ "ນຳໃຊ້ກັບ 7 ມື້" ໃຫ້ປະຢັດເວລາ
4. **👥 ສະມາຊິກ** → ເພີ່ມສະມາຊິກ (ຊື່, ຊື່ຜູ້ໃຊ້, ລະຫັດຜ່ານ) → ແຈ້ງຊື່ຜູ້ໃຊ້ + ລະຫັດໃຫ້ແຕ່ລະຄົນ
5. **📊 ລາຍງານ** → ເບິ່ງ/Export ອາທິດ ຫຼື ເດືອນ → ກົດ Export Excel ແລ້ວແບ່ງປັນຜ່ານ WhatsApp/Email ໄດ້
6. **⚙️ ຕັ້ງຄ່າວົງ** → ປັບ % ທີ່ຕ້ອງເບິ່ງ, ຄະແນນ, ຈຳນວນ Freeze, ເວລາແຈ້ງເຕືອນເລີ່ມຕົ້ນ

## 📏 ກົດຂອງລະບົບ (ປັບໄດ້ໃນ ⚙️ ຕັ້ງຄ່າວົງ)

- **1 ມື້** = 00:00 – 23:59 ເວລາລາວ
- **ສຳເລັດ** = ເບິ່ງແຕ່ລະຄລິບໃນຊຸດຂອງມື້ນັ້ນ ຢ່າງໜ້ອຍ **90%** ຂອງຄວາມຍາວ
- **ຄະແນນ** = 10/ຄັ້ງ, + 20 ໂບນັດທຸກໆ 7 ມື້ຂອງ Streak
- **Streak Freeze** = 2 ຄັ້ງ/ເດືອນ, ໃຊ້ອັດຕະໂນມັດເມື່ອລືມ 1 ມື້, ເຕີມໃໝ່ທຸກວັນທີ 1
- **ແຈ້ງເຕືອນ**: ປະຈຳວັນ (ຄ່າເລີ່ມຕົ້ນ 08:00) → Streak ໃກ້ຫາຍ (21:00) → ຂໍ້ຄວາມ Freeze/Streak ຂາດ ສົ່ງຕອນເຊົ້າມື້ຖັດໄປ (ບໍ່ລົບກວນຕອນເດິກ)

---

## 🆘 ແກ້ບັນຫາ

| ບັນຫາ | ວິທີແກ້ |
|---|---|
| Login ບໍ່ໄດ້ "ຊື່ຜູ້ໃຊ້ ຫຼື ລະຫັດຜ່ານບໍ່ຖືກຕ້ອງ" | ກວດວ່າໃນ Supabase → Users ມີອີເມວ `ຊື່ຜູ້ໃຊ້@hms.local` ແລະ ຖືກ Confirm ແລ້ວ |
| Admin ເພີ່ມສະມາຊິກບໍ່ໄດ້ (error ກ່ຽວກັບ email) | ປ່ຽນ `MEMBER_EMAIL_DOMAIN` (secret) ແລະ `memberEmailDomain` (config.dart) ເປັນອັນດຽວກັນ ເຊັ່ນ `hmsband.app` |
| ບໍ່ໄດ້ຮັບແຈ້ງເຕືອນ | 1) ກວດ `net._http_response` (ຂັ້ນຕອນທີ 5) 2) Run `select * from notification_queue order by id desc limit 20;` ເບິ່ງຖັນ `error` (ຖ້າ `no_device` = ເຄື່ອງຍັງບໍ່ລົງທະບຽນ, ໃຫ້ Login ໃໝ່ ແລະ ອະນຸຍາດແຈ້ງເຕືອນ) 3) ມືຖື Xiaomi/Oppo/Vivo: ເບິ່ງຄຳແນະນຳໃນໜ້າ ຕັ້ງຄ່າ ຂອງແອັບ |
| ຄລິບຫຼິ້ນບໍ່ໄດ້ (Error 150/153) | ເຈົ້າຂອງຄລິບປິດການ Embed — ເລືອກຄລິບອື່ນ |
| ກົດ "ສຳເລັດ" ແລ້ວ error "ຍັງເບິ່ງຄລິບບໍ່ຄົບ" | Admin ອາດປ່ຽນຕາຕະລາງຂອງມື້ນີ້ລະຫວ່າງຊ້ອມ → ອອກແລ້ວເຂົ້າໜ້າຊ້ອມໃໝ່ |
| Build Android error ກ່ຽວກັບ desugaring | Run `python3 tools/setup_android.py` ອີກຄັ້ງ ແລ້ວ `flutter clean && flutter pub get` |

---

## ⚠️ ສິ່ງທີ່ຄວນຮູ້

- **Code ນີ້ຍັງບໍ່ທັນໄດ້ Build ເທື່ອ** ເພາະບ່ອນທີ່ຂຽນບໍ່ມີ Flutter SDK. ສ່ວນຖານຂໍ້ມູນ (SQL) ໄດ້ທົດສອບກັບ PostgreSQL ແລ້ວ (Streak, Freeze, ຄະແນນ, Badge, ແຈ້ງເຕືອນ, ສິດການເຂົ້າເຖິງ). ຕອນ Build ຄັ້ງທຳອິດ ອາດມີ error ນ້ອຍໆ ເນື່ອງຈາກເວີຊັນ package ປ່ຽນ — ສົ່ງ error ມາໃຫ້ຂ້ອຍແກ້ໄດ້.
- **ຮູບໂປຣໄຟລ໌** ຕອນນີ້ໃຊ້ຕົວອັກສອນທຳອິດຂອງຊື່ + ສີ (ຍັງບໍ່ມີອັບໂຫຼດຮູບ)
- **Export** ເປັນໄຟລ໌ `.csv` ທີ່ເປີດໃນ Excel ໄດ້ (ຮອງຮັບພາສາລາວ). ຍັງບໍ່ມີ PDF
- **ຄລິບ YouTube ດາວໂຫຼດເກັບໄວ້ບໍ່ໄດ້** ຕາມກົດຂອງ YouTube — ຕ້ອງມີເນັດຕອນຊ້ອມ
- ພາສາໃນແອັບເປັນລາວທັງໝົດ (ຍັງບໍ່ມີພາສາມົ້ງ)

---

## 🆕 ອັບເດດ v1.1 — ໂລໂກ້ HMS, Font ລາວ, ສະມາຊິກສ້າງບັນຊີເອງ

1. **Font:** ວາງໄຟລ໌ Font (ເຊັ່ນ Lao_Ketmany2) ໄວ້ທີ່ `app/assets/fonts/hms_lao.ttf`
2. **SQL:** Run `supabase/migrations/003_signup.sql` ໃນ SQL Editor
3. **Function:** `npx supabase@latest functions deploy signup --no-verify-jwt --project-ref YOUR_PROJECT_REF`
4. **ໄອຄອນ + Splash** (ໃນໂຟນເດີ `app`):
   ```bash
   flutter pub get
   dart run flutter_launcher_icons
   dart run flutter_native_splash:create
   ```
5. Build ໃໝ່: `flutter build apk --release --split-per-abi`

Admin ເປີດ/ປິດການສະໝັກ ແລະ ຕັ້ງ "ລະຫັດວົງ" ໄດ້ທີ່ **Admin → ⚙️ ຕັ້ງຄ່າວົງ**.

---

## 🆕 ອັບເດດ v1.2 — ຈຳນວນຄັ້ງຕໍ່ມື້ + Shorebird (ອັບເດດແອັບເອງ)

**ຈຳນວນຄັ້ງຕໍ່ມື້:** Run `001_schema.sql` ສະບັບໃໝ່ອີກຄັ້ງໃນ SQL Editor (ຂໍ້ມູນເກົ່າບໍ່ຫາຍ).
Admin ປ່ຽນໄດ້ທີ່ **Admin → ⚙️ ຕັ້ງຄ່າວົງ → ຈຳນວນຄັ້ງທີ່ຕ້ອງຊ້ອມຕໍ່ມື້** (1–5). Streak ນັບເມື່ອຊ້ອມຄົບຈຳນວນຂອງມື້ນັ້ນ.

**Shorebird (Windows PowerShell):**
```powershell
Set-ExecutionPolicy RemoteSigned -scope CurrentUser
irm https://shorebird.dev/install.ps1 | iex
# ປິດ ແລ້ວເປີດ Terminal ໃໝ່
shorebird login
cd app
shorebird init
shorebird release android --artifact apk      # ສ້າງ APK ທີ່ແຈກໃຫ້ສະມາຊິກ (ເທື່ອດຽວ)
```
ຕໍ່ໄປເມື່ອແກ້ໂຄດ Dart (ໜ້າຕາ/ຟັງຊັນ): `shorebird patch android` → ສະມາຊິກປິດ-ເປີດແອັບ 2 ເທື່ອ ກໍໄດ້ເວີຊັນໃໝ່.
ສິ່ງທີ່ຍັງຕ້ອງສ້າງ APK ໃໝ່: ໄອຄອນ, ຮູບ/Font (assets), package ທີ່ມີໂຄດ Android, ປ່ຽນລຸ້ນ Flutter
→ ປ່ຽນ `version:` ໃນ pubspec.yaml (ເຊັ່ນ 1.0.1+2) ແລ້ວ `shorebird release android --artifact apk` ໃໝ່.

## 🆕 ອັບເດດ v1.3 — ຮູບໂປຣໄຟລ໌
- ກົດທີ່ຮູບວົງມົນໃນໜ້າ **ໂປຣໄຟລ໌** → ເລືອກຮູບຈາກຄັງຮູບ / ຖ່າຍຮູບ / ລຶບຮູບ
- ຮູບຖືກຫຍໍ້ເປັນ 512px ອັດຕະໂນມັດ ແລະ ຂຶ້ນໃນໜ້າທີມ, ອັນດັບ ແລະ Admin → ສະມາຊິກ
- Server: ແລ່ນ `supabase/migrations/004_avatars.sql` ໃນ SQL Editor ເທື່ອດຽວ
- ເພີ່ມແພັກເກດ `image_picker` → **ຕ້ອງສ້າງ release ໃໝ່** (patch ໃຊ້ບໍ່ໄດ້):
  `shorebird release android --artifact apk` (ເວີຊັນ 1.0.1+2) ແລ້ວສົ່ງ APK ໃໝ່
