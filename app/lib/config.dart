// ⚠️ ແກ້ຄ່າເຫຼົ່ານີ້ໃຫ້ກົງກັບໂປຣເຈັກ Supabase ຂອງເຈົ້າ
// (Supabase Dashboard → Project Settings → API)
class AppConfig {
static const supabaseUrl = 'https://xafjtynmzlqzuhbfjluq.supabase.co';
static const supabaseAnonKey = 'sb_publishable_BaGOMP_x-mY4Nh7pMLrS4w_XyhYz--4';

  // ໃຊ້ສ້າງອີເມວພາຍໃນຈາກຊື່ຜູ້ໃຊ້ (ເຊັ່ນ nou → nou@hms.local)
  // ຕ້ອງກົງກັບ MEMBER_EMAIL_DOMAIN ໃນ Edge Function admin-users
  static const memberEmailDomain = 'hms.local';

  static const appName = 'HMS ຊ້ອມສຽງ';
}
