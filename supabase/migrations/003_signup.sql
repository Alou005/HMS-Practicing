-- =====================================================================
--  ເປີດໃຫ້ສະມາຊິກສ້າງບັນຊີເອງ
--  Run ໃນ Supabase SQL Editor (Run ຊ້ຳໄດ້ ບໍ່ເສຍຫາຍ)
-- =====================================================================

-- ເປີດ/ປິດ ການສະໝັກເອງ (ຄ່າເລີ່ມຕົ້ນ: ເປີດ)
alter table public.app_settings
  add column if not exists signup_enabled boolean not null default true;

-- ລະຫັດວົງ (ບໍ່ບັງຄັບ): ຖ້າຫວ່າງ = ໃຜກໍສະໝັກໄດ້, ຖ້າຕັ້ງ = ຕ້ອງໃສ່ລະຫັດນີ້ຈຶ່ງສະໝັກໄດ້
alter table public.app_settings
  add column if not exists signup_code text;

-- ສິດ: ແຖວໃໝ່ຖືກຄຸມດ້ວຍ policy ເດີມ (ອ່ານ = ທຸກຄົນທີ່ login, ແກ້ = admin)
grant select, update on public.app_settings to authenticated;
