# ⚡ QUICK REFERENCE CARD - GitHub Actions CI/CD

## 🚀 3-STEP SETUP

### Step 1: Copy File
```bash
mkdir -p .github/workflows
cp build.yml .github/workflows/
```

### Step 2: Add Secrets
Go to: **Repository Settings → Secrets and Variables → Actions**

**Minimum Required:**
```
FIREBASE_TOKEN          ← firebase login:ci
DATABASE_URL_PROD       ← postgres://user:pass@host/db
DEPLOYMENT_PLATFORM     ← (Variable) railway/render/heroku
```

### Step 3: Push
```bash
git add .github/workflows/build.yml
git commit -m "Add CI/CD"
git push origin main
```

---

## 🔐 SECRETS CHECKLIST

### Firebase
- [ ] FIREBASE_TOKEN
```bash
npm install -g firebase-tools
firebase login:ci
# Copy token here
```

### Database
- [ ] DATABASE_URL_PROD
```
postgres://user:password@host:5432/dbname
```

### Deployment (Choose ONE)

#### Railway (Easiest)
- [ ] RAILWAY_TOKEN
```bash
npm install -g @railway/cli
railway login
# Go to railway.app → Account → API Tokens
```

#### Render
- [ ] RENDER_DEPLOY_HOOK
```
https://api.render.com/deploy/srv-xxxxx?key=xxxxx
```

#### Heroku
- [ ] HEROKU_API_KEY
- [ ] HEROKU_APP_NAME
- [ ] HEROKU_EMAIL

### Optional
- [ ] SLACK_WEBHOOK (for notifications)
- [ ] PLAY_STORE_SERVICE_ACCOUNT (for Play Store)

---

## 📊 WHAT RUNS AUTOMATICALLY

### On `git push origin main`
```
✅ Build Flutter (APK + AAB + iOS)
✅ Test Flutter (unit tests + coverage)
✅ Build Backend (Node.js)
✅ Test Backend (Jest tests)
✅ Deploy to Firebase Hosting
✅ Deploy Backend (Railway/Render/Heroku)
✅ Run DB Migrations
✅ Send Slack Notification
✅ Create GitHub Release
```

### On `git push origin develop`
```
✅ Build Flutter
✅ Build Backend
✅ Test everything
❌ No deployment
```

### On Pull Request
```
✅ Build everything
✅ Run all tests
❌ No deployment
```

---

## 🎯 COMMON COMMANDS

### Trigger Workflow Manually
Go to: **Actions → Build & Deploy → Run workflow**

### View Logs
**Actions → Click workflow run → Expand job**

### Regenerate Firebase Token
```bash
firebase logout
firebase login:ci
# Update FIREBASE_TOKEN secret
```

### Test Deployment Locally
```bash
# Flutter
flutter build apk --release
flutter test

# Backend
npm run build
npm test
npm start
```

---

## 🟢 SUCCESS INDICATORS

### Green Checkmark ✅
All jobs passed → App deployed successfully

### View Live App
- **Frontend:** https://ghost-net-tracker.web.app
- **Backend:** https://ghost-net-tracker-backend.railway.app

### Test Backend
```bash
curl https://ghost-net-tracker-backend.railway.app/health
```

---

## ❌ QUICK DEBUG

| Error | Fix |
|-------|-----|
| Flutter not found | Update FLUTTER_VERSION in build.yml |
| Firebase token invalid | Run `firebase login:ci` again |
| DB connection failed | Check DATABASE_URL_PROD format |
| Deployment failed | Check deployment platform secret |
| Tests failing | Run `npm test` / `flutter test` locally first |

---

## 📁 FILE STRUCTURE

```
your-repo/
├── .github/
│   └── workflows/
│       └── build.yml              ← Copy here
├── app/
│   ├── lib/
│   ├── pubspec.yaml
│   └── ...
├── backend/
│   ├── src/
│   ├── package.json
│   └── ...
└── README.md
```

---

## 💡 QUICK TIPS

### Skip Deployment on This Push
Add `[skip ci]` to commit message:
```bash
git commit -m "Update docs [skip ci]"
```

### Manual Release
```bash
git tag v1.0.0
git push origin v1.0.0
# Auto-deploys to Play Store + GitHub Releases
```

### Monitor Status
Add badge to README:
```markdown
![CI/CD](https://github.com/your-username/your-repo/workflows/Build%20&%20Deploy/badge.svg)
```

---

## 🆘 STILL STUCK?

1. Check **Actions → [your workflow] → Logs**
2. Search error message in logs
3. Compare your secrets with this checklist
4. Try regenerating secrets
5. Run tests locally: `npm test` / `flutter test`

---

## ✨ AFTER FIRST DEPLOY

### Celebrate! 🎉

You now have:
- ✅ Automated testing on every push
- ✅ Automated deployment to production
- ✅ iOS/Android/Web builds
- ✅ Database migrations
- ✅ Slack notifications
- ✅ GitHub Releases

**Your hackathon project is now production-ready!** 🚀
