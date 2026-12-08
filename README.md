# تطبيق مدرسة البشير الابتدائية — نسخة iOS (Swift / Xcode)

مشروع iOS أصلي متكامل (SwiftUI + `WKWebView`) مكافئ لتطبيق الأندرويد `iq.edu.albashir.school` (`v1.0.1`)، مهيّأ للفتح مباشرة في **Xcode** على جهاز Mac، وللتشغيل على أجهزة iPhone و iPad، والنشر عبر **TestFlight** و **App Store**.

---

## الميزات المدمجة في المشروع

- **واجهة iOS أصلية متوافقة مع المنطقة الآمنة (Safe Area):** تعرض تطبيق مدرسة البشير (`https://albashir-school.aghay8938.workers.dev/`) مع مراعاة الـ Dynamic Island وشريط الحالة والـ Home Indicator بدقة، وتدعم الوضع الفاتح والداكن.
- **شاشة بداية مطابقة لهوية التطبيق:** `LaunchScreen.storyboard` + انتقال سلس باللون `#EAF7F2` وشعار المدرسة الدائري بدون وميض أبيض.
- **أيقونة App Store قياسية:** `AppIcon-1024.png` بدقة `1024×1024` بصيغة `RGB` بدون قناة شفافية (مطابق تماماً لشروط App Store Connect).
- **اختصارات الشاشة الرئيسية (Home Screen Quick Actions):** عند الضغط المطوّل على أيقونة التطبيق في الآيفون تظهر الاختصارات الأربعة نفسها الموجودة في نسخة الأندرويد:
  1. الواجبات البيتية (`/?screen=homework`)
  2. التواصل مع الأساتذة (`/?screen=teacher_contact`)
  3. الدرجات (`/?screen=grades`)
  4. التبليغات العلمية (`/?screen=academic_notifications`)
- **دعم الطباعة الأصلية (AirPrint):** ربط `window.print()` تلقائياً بنافذة الطباعة وحفظ PDF الأصلية في iOS.
- **دعم تحميل وحفظ بطاقات الدخول والملفات:** التقاط تنزيلات `data:` / `blob:` (مثل بطاقات الباركود QR) والملفات العادية وعرض نافذة المشاركة iOS Share Sheet لحفظها في الصور أو الملفات أو مشاركتها.
- **دعم الكاميرا والميكروفون والوسائط:** أذونات عربية وإنجليزية موضّحة في `Info.plist` وموافقة مدمجة لـ `MediaRecorder` والتسجيل الصوتي وفيديوهات YouTube المدمجة.
- **الروابط الخارجية:** فتح روابط Telegram / WhatsApp / الاتصال / البريد في تطبيقاتها الأصلية، وفتح المواقع الخارجية داخل `SFSafariViewController` دون مغادرة التطبيق.
- **التعافي التلقائي عند انقطاع الإنترنت:** شاشة خطأ عربية أنيقة + مراقبة الشبكة عبر `NWPathMonitor` لإعادة التحميل تلقائياً فور عودة الاتصال + السحب للأسفل للتحديث (Pull-to-Refresh).
- **بيان الخصوصية (`PrivacyInfo.xcprivacy`):** مضاف ومجهز لمتطلبات Apple App Store Connect.

---

## خطوات التشغيل والبناء على Mac (Xcode)

1. انسخ مجلد `AlBashirSchool-iOS` بالكامل إلى جهاز Mac.
2. افتح الملف **`AlBashirSchool.xcodeproj`** باستخدام Xcode 15 أو أحدث.
3. من الشريط الأيسر اضغط على المشروع **`AlBashirSchool`** → اختر الهدف (**Target**) **`AlBashirSchool`** → تبويب **Signing & Capabilities**.
4. فعّل **Automatically manage signing** واختر حسابك في **Team**.
   - إذا كنت تستخدم حساب Apple ID مجاني للتجربة على جهازك وكان المعرّف `iq.edu.albashir.school` محجوزاً، غيّر **Bundle Identifier** مؤقتاً (مثلاً: `iq.edu.albashir.school.dev`).
5. وصل جهاز iPhone بالكابل (أو اختر محاكي iPhone Simulator) ثم اضغط **Run (⌘R)**.

---

## خطوات الرفع إلى TestFlight و App Store

1. تأكد من اختيار جهاز الوجهة في أعلى Xcode على **Any iOS Device (arm64)**.
2. من القائمة العلوية اختر: **Product → Archive**.
3. بعد اكتمال الأرشفة، تفتح نافذة **Organizer** → اضغط **Distribute App** → اختر **App Store Connect** → **Upload**.
4. من لوحة [App Store Connect](https://appstoreconnect.apple.com) اختر النسخة لإرسالها إلى **TestFlight** أو للمراجعة في **App Store**.

---

## ملاحظات تقنية مهمة قبل النشر على App Store

1. **الإشعارات في الخلفية (Push Notifications):**
   - إشعارات الويب (Web Push / `PushManager`) في iOS تعمل فقط عند تثبيت الموقع كـ PWA من متصفح Safari، ولا تعمل في الخلفية داخل `WKWebView`.
   - إذا أردت وصول الإشعارات والتطبيق مغلق داخل نسخة الـ App Store، ستحتاج لاحقاً إلى تفعيل **Push Notifications** من تبويب **Signing & Capabilities** في Xcode وربط **APNs** في خادم Cloudflare Worker الخاص بالمدرسة لإرسال الإشعارات إلى رموز الأجهزة (`deviceToken`).
2. **الروابط الشاملة (Universal Links) — اختياري:**
   - لفتح روابط `https://albashir-school.aghay8938.workers.dev/` مباشرة داخل تطبيق الآيفون، أضف ملف `/.well-known/apple-app-site-association` على الخادم، ثم أضف القدرة **Associated Domains** (`applinks:albashir-school.aghay8938.workers.dev`) في Xcode.
3. **حساب تجريبي لمراجعة Apple:**
   - عند تقديم التطبيق لمراجعة App Store، احرص على تزويد فريق مراجعة Apple في قسم *App Review Information* ببيانات دخول تجريبية (رمز طالب أو حساب اختبار) لتسريع الموافقة.

---

## البناء السحابي وتشغيل محاكي iOS من Windows (عبر GitHub Actions + Appetize.io)

يتضمن المشروع ملف بناء تلقائي جاهز في `.github/workflows/build-ios.yml` يبني نسختين على سيرفرات macOS السحابية مجاناً بدون الحاجة لجهاز Mac:

1. **نسخة المحاكي (`AlBashirSchool-Simulator.app.zip`):** مجمّعة بمعماريتي `arm64 + x86_64` وجاهزة للرفع مباشرة إلى [Appetize.io](https://appetize.io) لتجربة التطبيق في محاكي iPhone تفاعلي داخل المتصفح على Windows.
2. **ملف IPA غير موقّع (`AlBashirSchool-unsigned.ipa`):** جاهز للتثبيت على الآيفون عبر **Sideloadly** أو **AltStore** أو إعادة التوقيع.

### خطوات البناء السحابي والتجربة على المحاكي:
1. أنشئ مستودعاً جديداً على [GitHub](https://github.com/new) وارفع **محتويات مجلد `AlBashirSchool-iOS`** مباشرة في جذر المستودع (بحيث يكون المسار `.github/workflows/build-ios.yml` في الجذر).
2. افتح تبويب **Actions** في المستودع — سيبدأ الـ Workflow المسمى **`Build iOS App (Simulator & Unsigned IPA)`** تلقائياً (أو اضغط **Run workflow**).
3. بعد انتهاء البناء (حوالي 2–4 دقائق)، نزّل الملفات من قسم **Artifacts** أسفل الصفحة:
   - **`AlBashirSchool-iOS-Simulator-Appetize`**: فك الضغط مرة واحدة لتحصل على `AlBashirSchool-Simulator.app.zip` ثم ارفعه إلى [Appetize.io](https://appetize.io/upload) واضغط **Tap to Play** لتشغيل التطبيق في محاكي آيفون مباشرة داخل المتصفح.
   - **`AlBashirSchool-iOS-Unsigned-IPA`**: فك الضغط مرة واحدة لتحصل على `AlBashirSchool-unsigned.ipa` لتثبيته على جهاز iPhone عبر Sideloadly أو AltStore.

---

## إعادة توليد المشروع (اختياري)

ملف `AlBashirSchool.xcodeproj` جاهز للفتح مباشرة بدون أي أدوات إضافية. وفي حال رغبتك مستقبلاً بإعادة توليده باستخدام [XcodeGen](https://github.com/yonaskolb/XcodeGen)، يتوفر ملف `project.yml` في جذر المجلد (`xcodegen generate`).
