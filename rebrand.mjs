import fs from 'fs';
import path from 'path';
import { execSync } from 'child_process';
import { fileURLToPath } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const CONFIG_PATH = path.join(__dirname, 'brand_config.json');

const TEXT_EXTENSIONS = new Set([
  '.dart', '.kt', '.java', '.xml', '.kts', '.gradle', '.yaml', '.yml',
  '.js', '.mjs', '.html', '.css', '.json', '.properties', '.plist',
]);

const SKIP_DIRS = new Set([
  '.git', '.dart_tool', 'build', 'node_modules', '.idea', '.gradle', 'ios', 'windows', 'macos', 'linux', 'web',
]);

function walkFiles(dir, out = []) {
  if (!fs.existsSync(dir)) return out;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP_DIRS.has(entry.name)) continue;
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      walkFiles(full, out);
    } else if (TEXT_EXTENSIONS.has(path.extname(entry.name).toLowerCase())) {
      out.push(full);
    }
  }
  return out;
}

function moveKotlinPackageIfNeeded(androidRoot, oldPkg, newPkg) {
  if (!oldPkg || !newPkg || oldPkg === newPkg) return false;
  const ktBase = path.join(androidRoot, 'app', 'src', 'main', 'kotlin');
  const oldDir = path.join(ktBase, ...oldPkg.split('.'));
  const newDir = path.join(ktBase, ...newPkg.split('.'));
  if (!fs.existsSync(oldDir)) return false;

  fs.mkdirSync(newDir, { recursive: true });
  for (const file of fs.readdirSync(oldDir)) {
    const src = path.join(oldDir, file);
    const dst = path.join(newDir, file);
    if (fs.statSync(src).isFile()) {
      let content = fs.readFileSync(src, 'utf8');
      content = content.replaceAll(`package ${oldPkg}`, `package ${newPkg}`);
      fs.writeFileSync(dst, content, 'utf8');
      fs.unlinkSync(src);
    }
  }
  return true;
}

function updatePubspecVersion(pubspecPath, newVersion) {
  if (!fs.existsSync(pubspecPath) || !newVersion) return false;
  const orig = fs.readFileSync(pubspecPath, 'utf8');
  const updated = orig.replace(/^version:\s*.+$/m, `version: ${newVersion}`);
  if (updated !== orig) {
    fs.writeFileSync(pubspecPath, updated, 'utf8');
    return true;
  }
  return false;
}

function main() {
  if (!fs.existsSync(CONFIG_PATH)) {
    console.error('❌ لم يتم العثور على brand_config.json');
    process.exit(1);
  }

  const config = JSON.parse(fs.readFileSync(CONFIG_PATH, 'utf8'));
  const prev = config.previous || {};
  const next = config.target || {};
  const adminRoot = path.resolve(__dirname, config.adminAppDir || '../AlQahoumAdmin');

  // ترتيب الاستبدال من الأطول للأقصر لمنع التداخل
  const replacements = [];
  const keys = [
    'adminAuthEmail',
    'vercelBaseUrl',
    'notificationChannelId',
    'offlineSecret',
    'bankWebhookSecret',
    'clientPackageId',
    'adminPackageId',
    'firebaseProjectId',
    'emailDomain',
    'supportPhone',
    'controlPanelTitle',
    'clientAppNameAr',
    'adminAppNameAr',
    'clientShortNameAr',
  ];

  for (const k of keys) {
    const from = String(prev[k] || '').trim();
    const to = String(next[k] || '').trim();
    if (from && to && from !== to) {
      replacements.push([from, to]);
    }
  }

  let changedFiles = 0;

  if (replacements.length > 0) {
    const targetDirs = [
      path.join(__dirname, 'lib'),
      path.join(__dirname, 'android'),
      path.join(__dirname, 'Control Panel'),
      path.join(__dirname, 'alqahoum-webhook'),
      path.join(adminRoot, 'lib'),
      path.join(adminRoot, 'android'),
    ];

    const files = [];
    for (const d of targetDirs) walkFiles(d, files);
    for (const extra of [
      path.join(__dirname, 'pubspec.yaml'),
      path.join(adminRoot, 'pubspec.yaml'),
    ]) {
      if (fs.existsSync(extra)) files.push(extra);
    }

    for (const filePath of files) {
      const orig = fs.readFileSync(filePath, 'utf8');
      let updated = orig;
      for (const [from, to] of replacements) {
        updated = updated.replaceAll(from, to);
      }
      if (updated !== orig) {
        fs.writeFileSync(filePath, updated, 'utf8');
        changedFiles++;
      }
    }
  }

  // نقل MainActivity.kt عند تغيير Package ID
  if (moveKotlinPackageIfNeeded(path.join(__dirname, 'android'), prev.clientPackageId, next.clientPackageId)) {
    changedFiles++;
  }
  if (moveKotlinPackageIfNeeded(path.join(adminRoot, 'android'), prev.adminPackageId, next.adminPackageId)) {
    changedFiles++;
  }

  // تحديث رقم الإصدار
  if (updatePubspecVersion(path.join(__dirname, 'pubspec.yaml'), next.clientVersion)) changedFiles++;
  if (updatePubspecVersion(path.join(adminRoot, 'pubspec.yaml'), next.adminVersion)) changedFiles++;

  // نسخ الشعار الجديد وتوليد الأيقونة إذا تم تحديده
  const logoSrc = String(config.logoSourcePath || '').trim();
  if (logoSrc) {
    const resolvedLogo = path.isAbsolute(logoSrc) ? logoSrc : path.join(__dirname, logoSrc);
    if (fs.existsSync(resolvedLogo)) {
      const clientLogo = path.join(__dirname, 'assets', 'images', 'logo.jpg');
      fs.copyFileSync(resolvedLogo, clientLogo);
      const adminLogo = path.join(adminRoot, 'assets', 'images', 'logo.jpg');
      if (fs.existsSync(path.dirname(adminLogo))) {
        fs.copyFileSync(resolvedLogo, adminLogo);
      }
      console.log('🖼️ تم تحديث الشعار بنجاح. جاري توليد أيقونات التطبيق...');
      try {
        execSync('dart run flutter_launcher_icons', { cwd: __dirname, stdio: 'inherit' });
      } catch (_) {
        console.log('⚠️ تعذر تشغيل flutter_launcher_icons تلقائياً — يمكنك تشغيله يدوياً.');
      }
    } else {
      console.log(`⚠️ لم يتم العثور على ملف الشعار: ${resolvedLogo}`);
    }
  }

  // حفظ القيم الجديدة كـ previous للمرة القادمة
  config.previous = { ...next };
  fs.writeFileSync(CONFIG_PATH, JSON.stringify(config, null, 2) + '\n', 'utf8');

  console.log(`\n✅ اكتمل التخصيص بنجاح! عدد الملفات المحدّثة: ${changedFiles}`);
  console.log('📌 الخطوات المتبقية للعميل الجديد:');
  console.log('   1) ضع google-services.json الجديد في android/app/ (وفي AlQahoumAdmin/android/app/)');
  console.log('   2) ارفع alqahoum-webhook إلى مشروع Vercel الجديد مع متغيرات .env الجديدة');
  console.log('   3) ارفع Control Panel إلى مستودع GitHub الجديد');
  console.log('   4) ابنِ التطبيق: flutter build apk --release');
}

main();
