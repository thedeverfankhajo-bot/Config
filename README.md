# Bedrock Network — PocketMine-MP API 5 + WaterdogPE

پکیج شبکهٔ ماینکرفت بدراک با دو سرور PocketMine-MP و یک پروکسی WaterdogPE:

- **Proxy / WaterdogPE** — تنها نقطهٔ اتصال عمومی بازیکنان؛ Xbox Live authentication روشن.
- **Lobby** — ورود/ثبت‌نام حساب با فرم، منوی انتخاب سرور و انتقال به رول‌پلی.
- **Roleplay** — چت و دستورهای نقش‌آفرینی، شغل، کیف پول، پرداخت بازیکن‌به‌بازیکن و پاداش فعالیت.
- **NetworkSuite** — پلاگین اختصاصی این مخزن برای Login، Lobby و RP.
- **MultiWorld** و **WDPEPMTransfer** — افزونه‌های جانبی برای مدیریت دنیا و انتقال بین سرورها.

> این مخزن در ابتدا خالی بود. محتویات فعلی، فایل‌های منبع/پیکربندی و نصب‌گر هستند؛ فایل‌های باینری چندصد مگابایتی PocketMine و Waterdog داخل Git نگهداری نمی‌شوند. نصب‌گر آن‌ها را مستقیماً از منابع اصلی/منتشرکننده می‌گیرد تا نسخهٔ باینری قدیمی یا دستکاری‌شده در مخزن قرار نگیرد. GitHub Release / Actions برای خروجی بستهٔ اجرایی در نظر گرفته شده است.

## چیدمان شبکه

```text
Minecraft Bedrock clients
          |
          | UDP 19132 (public)
          v
   WaterdogPE (Java 17+)
      |             |
      |             +---- 127.0.0.1:19134  PocketMine RP
      |
      +------------------ 127.0.0.1:19133  PocketMine Lobby
```

پورت‌های 19133 و 19134 باید فقط روی loopback در دسترس باشند. پورت عمومی UDP/19132 را در فایروال باز کنید. بازیکنان نباید بتوانند مستقیم به پورت‌های backend متصل شوند.

## نصب روی Linux

نیازمندی‌ها: Linux x86_64، `bash`, `curl`, `tar`, `unzip`, `python3`, `sha256sum`, حداقل Java 17 و فضای دیسک کافی. برای دو سرور و پروکسی، 4 GB RAM حداقل عملی و 6–8 GB پیشنهاد می‌شود؛ میزان مناسب به تعداد بازیکنان و افزونه‌ها بستگی دارد.

```bash
git clone https://github.com/thedeverfankhajo-bot/Config.git
cd Config
bash scripts/install.sh "$HOME/bedrock-network"
```

نصب‌گر دو نسخهٔ PocketMine-MP را جداگانه دریافت می‌کند، افزونه‌ها را می‌سازد/نصب می‌کند، WaterdogPE را می‌گیرد و فایل‌های پیکربندی پایه را ایجاد می‌کند. نصب‌گر برای ساخت PHAR از PHP همراه PocketMine استفاده می‌کند.

سپس یک‌بار تنظیمات امنیتی backend را اعمال کنید و شبکه را اجرا کنید:

```bash
bash scripts/secure-downstreams.sh "$HOME/bedrock-network"
bash scripts/start-network.sh "$HOME/bedrock-network"
```

برای توقف امن، در کنسول هر پردازه دستور `stop` را بزنید؛ از بستن اجباری پنجره یا kill ناگهانی خودداری کنید.

## ورود و امنیت

1. WaterdogPE با `online_mode: true` ورود Xbox Live را تأیید می‌کند.
2. سرورهای PocketMine پشت پروکسی با `xbox-auth=false` اجرا می‌شوند؛ در `pocketmine.yml` آن‌ها `player.verify-xuid: false` لازم است. اسکریپت `secure-downstreams.sh` این مقدار را در پیکربندی موجود تنظیم می‌کند.
3. بازیکن در لابی برای حساب شبکه رمز ثبت می‌کند. رمز با `password_hash()` ذخیره می‌شود؛ متن رمز در فایل ذخیره نمی‌شود.
4. نشست موقت به XUID بازیکن وابسته است تا هنگام رفت‌وبرگشت میان لابی و RP دوباره رمز درخواست نشود.
5. انتقال کاربر از طریق دستور backend افزونهٔ WDPEPMTransfer انجام می‌شود؛ دستورهای proxy برای بازیکنان در `permissions_default` مجوز انتقال عمومی نمی‌گیرند.
6. هیچ پورت backend را در فایروال عمومی باز نکنید. اگر پروکسی و backend روی میزبان‌های جدا هستند، این تنظیم loopback قابل استفاده نیست و باید شبکهٔ خصوصی/VPN، ACL و مقادیر IP در config تغییر کند.

**مهم:** احراز هویت Xbox در Waterdog با ثبت‌نام/ورود حساب داخل NetworkSuite دو لایهٔ جدا هستند. هر دو در این طرح فعال‌اند.

## دستورهای بازیکن

### Lobby
- `/register` — باز کردن فرم ثبت‌نام
- `/login` — باز کردن فرم ورود
- `/menu` — منوی لابی
- `/rp` — انتقال به Roleplay

### Roleplay
- `/hub` — بازگشت به لابی
- `/rpme <متن>` — کنش نقش‌آفرینی
- `/do <متن>` — توصیف صحنه
- `/roll [حداکثر]` — تاس تصادفی
- `/balance` — مشاهدهٔ موجودی
- `/pay <بازیکن> <مقدار>` — انتقال پول
- `/jobs` — فهرست شغل‌ها
- `/job [miner|builder|farmer|courier]` — مشاهده/انتخاب شغل
- `/rules` — قوانین نقش‌آفرینی

فعالیت معدن‌کار و سازنده با محدودیت زمانی پاداش می‌گیرد تا شکستن/گذاشتن سریع بلوک راه سادهٔ فارم پول نباشد. دادهٔ اقتصاد RP در فایل JSON اختصاصی پلاگین نگهداری می‌شود.

## افزونه‌ها و نسخهٔ API

| جزء | کارکرد | سازگاری |
|---|---|---|
| NetworkSuite (اختصاصی) | Auth، lobby menu، RP، jobs، economy | PocketMine API 5 |
| WaterdogPE | پروکسی Bedrock و انتقال backend | Java 17+ |
| WDPEPMTransfer | انتقال PocketMine به سرورهای Waterdog | صفحهٔ افزونه برای PMMP 5 |
| MultiWorld | مدیریت worldهای PocketMine | نسخهٔ دانلودی اعلام‌شده برای API 5.36–5.99 |

نصب‌گر افزونه‌های جانبی را از VanillaMine می‌گیرد. مجوز و شرایط توزیع هر افزونهٔ ثالث متعلق به نویسندهٔ همان افزونه است.

## نکته‌های عملکرد و قابلیت‌ها

PocketMine-MP یک پیاده‌سازی سفارشی Bedrock است، نه سرور Vanilla Bedrock. بعضی قابلیت‌های Vanilla مانند redstone و هوش مصنوعی کامل mobها در هستهٔ آن وجود ندارد. این پکیج نقش‌آفرینی مبتنی بر سیستم‌های افزونه‌ای و worldهای PocketMine است؛ ادعای سازگاری کامل با Vanilla یا یک نقشهٔ ازپیش‌ساختهٔ حجیم ندارد.

برای بارگذاری نقشهٔ اختصاصی، world را در پوشهٔ سرور مربوط قرار دهید و با MultiWorld بارگذاری کنید. قبل از تولید جهان اصلی، از داده‌ها backup بگیرید.

## منابع رسمی

- PocketMine-MP docs: https://doc.pmmp.io/
- PocketMine installation: https://doc.pmmp.io/en/rtfd/installation/
- WaterdogPE setup: https://docs.waterdog.dev/waterdogpe-setup/starting-waterdog
- WaterdogPE proxy config: https://docs.waterdog.dev/waterdogpe-setup/proxy-configuration
- MultiWorld: https://plugins.vanillamine.com/p/MultiWorld
- WDPEPMTransfer: https://plugins.vanillamine.com/p/WDPEPMTransfer

## وضعیت اعتبارسنجی

CI نحو PHP و اسکریپت shell را بررسی می‌کند. اجرای واقعی سرور، اتصال Bedrock، سازگاری دقیق نسخهٔ کلاینت و پایداری افزونه‌های ثالث باید روی VPS مقصد نیز تست شود؛ این مخزن نمی‌تواند بدون اجرای واقعی روی همان محیط، ادعای تست end-to-end بدهد.
