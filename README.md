# Amr FC (تكتيك FC) — Flutter / Dart + Supabase

تطبيق أندرويد مبني بـ **Flutter / Dart** ومربوط بالكامل مع **Supabase** (Postgres + RLS + Storage + Realtime).

## بيانات Supabase المتصلة
- **Project Name:** `amr-fc`
- **Project ID:** `qhvnfmckhcitidbmnagj`
- **Region:** `eu-central-1`
- **URL:** `https://qhvnfmckhcitidbmnagj.supabase.co`
- **Storage Bucket:** `card-images` (لصور الكروت بدلاً من base64)
- **Tables:** `clubs`, `club_members`, `player_cards`, `squads`, `matches` (مع Realtime و RLS)

## المميزات الموجودة في التطبيق
- **التشكيلة (Squad Builder):** ملعب تفاعلي، 8 تشكيلات شهيرة، 4 أساليب لعب، حساب فوري لـ OVR / ATT / MID / DEF / CHEM، ودكة بدلاء 7 لاعبين.
- **مكتبة الكروت (Card Library):** عرض الكروت بأنماطها الـ 7 (`gold`, `icon`, `hero`, `toty`, `totw`, `silver`, `bronze`)، بحث وفلترة، مفضلة، إضافة/تعديل/حذف، ورفع الصور مباشرة على Supabase Storage.
- **المسودة (Draft):** وضعي **اللاعب المخفي** و**الصناديق السرية**.
- **محاكي المباريات (Match Simulator):** محاكاة دقيقة بدقيقة أو نتيجة فورية، إحصائيات كاملة (الاستحواذ، التسديدات، xG، التمريرات، البطاقات)، وحفظ تلقائي في السجل.
- **سجل المباريات (Match History):** عرض النتائج ونجوم المباريات ومسح السجل.
- **المزامنة السحابية:** تسجيل دخول بالبريد الإلكتروني وكلمة المرور، التبديل بين النوادي المشتركة (`amr-fc-main` افتراضياً)، ومزامنة فورية عبر Realtime.

## استخراج ملف الـ APK بدون تثبيت Flutter محلياً
ارفع مجلد `amr_fc_flutter` إلى Repo على GitHub (على branch `main`).
ملف `.github/workflows/build-android-apk.yml` سيعمل تلقائياً ويبني لك:
`build/app/outputs/flutter-apk/app-release.apk`
ويمكنك تحميله من تبويب **Actions** > **Upload APK artifact**.

## أو محلياً لو عندك Flutter SDK:
```bash
cd amr_fc_flutter
flutter create --platforms=android --org com.amrfc --project-name amr_fc .
flutter pub get
flutter build apk --release
```
