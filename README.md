# KinoGo — кино үзэх мобайл апп

Мобайл программчлалын хичээлийн багийн төсөл. Flutter дээр бичсэн.

- **Firebase Authentication** — имэйлээр бүртгүүлэх, нэвтрэх, нууц үг сэргээх
- **Cloud Firestore** — хэрэглэгч бүрийн үзсэн киноны түүх, демо түрээс, сарын багц
- **TMDB API** — алдартай, өндөр үнэлгээтэй кино, төрлөөр шүүх, хайлт, трейлер
- **Манай Movie API** (Node.js + PostgreSQL, BED411) — кинонд сэтгэгдэл, үнэлгээ үлдээх
- Демо сарын багц, түрээс (★7.0+ кино багцад багтана)

## Хавтасны бүтэц

```
lib/
├── main.dart                   # Firebase эхлүүлэх, доод цэс, багц/түрээс
├── common.dart                 # Өнгө, theme, жижиг функцууд
├── firebase_options.dart       # flutterfire configure үүсгэсэн
├── config/env.dart             # API key, Movie API хаяг
├── models/                     # movie, review, rental
├── services/
│   ├── tmdb_service.dart       # TMDB API дуудлага
│   ├── review_api.dart         # Манай Movie API дуудлага
│   ├── history_service.dart    # Firestore: үзсэн түүх
│   └── rental_service.dart     # Firestore: түрээс, багц
├── screens/                    # home, search, plan, profile, login, movie_page
└── widgets/                    # movie_card, movie_poster, reviews_section, message_view
```

---

## 1. Тохиргоо

```powershell
flutter pub get
Copy-Item env.example.json env.json
```

`env.json` дотор TMDB key-гээ бичнэ (https://www.themoviedb.org → Settings → API → **API Key**, үнэгүй):

```json
{
  "TMDB_API_KEY": "таны_key",
  "MOVIE_API_URL": "http://10.0.2.2:5000"
}
```

`env.json` нь `.gitignore`-д байгаа тул GitHub руу орохгүй. Key-гээ багийнхандаа чатаар өгнө.

**Firestore Rules:** Firebase Console → Firestore Database → Rules таб руу орж `firestore.rules` файлын агуулгыг тавиад **Publish** дарна.

**Ажиллуулах:** VS Code дээр **F5** (`.vscode/launch.json` нь `env.json`-ийг автоматаар уншина). Терминалаар бол:

```powershell
flutter run --dart-define-from-file=env.json
```

Тест: `flutter test`

### Movie API сервер (сэтгэгдэл)

Сэтгэгдэл хэсэг ажиллахын тулд BED411-ийн Movie API сервер асаалттай байх ёстой. Тэр төслийн хавтсанд:

```powershell
npm run dev
```

- **Android эмулятор:** `MOVIE_API_URL` нь `http://10.0.2.2:5000` хэвээрээ байна (эмуляторын хувьд компьютерийн localhost).
- **Жинхэнэ утас:** утас, компьютер нэг Wi-Fi-д байх ёстой. `ipconfig`-оор компьютерийн IPv4 хаягийг олоод `http://192.168.x.x:5000` гэж бичнэ. Windows Firewall 5000 портыг хааж магадгүй.
- **Chrome (web):** `http://localhost:5000`. Серверт CORS идэвхтэй байх шаардлагатай.

Сервер асаагүй үед ч апп ажиллана, зөвхөн сэтгэгдэл хэсэгт "холбогдож чадсангүй" гэж гарна.

TMDB-ийн кино манай API-д нэр, оноороо холбогдоно. Тухайн кино манай санд байхгүй бол анхны сэтгэгдэл бичих үед `POST /movies`-оор автоматаар нэмэгдэнэ.

---

## 2. Багаар ажиллах

Repo: https://github.com/EnkhjinTs/mobile-app

Код `main` branch дээр байгаа. Гишүүн бүр өөрийн хэсгээ branch дээр сайжруулж, pull request-ээр нэгтгэнэ.

| Хэсэг | Файлууд |
|---|---|
| Firebase (нэвтрэлт, түүх, багц) | `lib/main.dart`, `lib/screens/login_form.dart`, `lib/screens/profile_tab.dart`, `lib/screens/plan_tab.dart`, `lib/services/history_service.dart`, `lib/services/rental_service.dart`, `firestore.rules` |
| TMDB (кино, хайлт, дэлгэрэнгүй) | `lib/config/`, `lib/models/movie.dart`, `lib/services/tmdb_service.dart`, `lib/screens/home_tab.dart`, `lib/screens/search_tab.dart`, `lib/screens/movie_page.dart`, `lib/widgets/movie_card.dart`, `lib/widgets/movie_poster.dart` |
| Movie API (сэтгэгдэл) | `lib/models/review.dart`, `lib/services/review_api.dart`, `lib/widgets/reviews_section.dart` |

### Шинэ гишүүн эхлэх

```powershell
git clone https://github.com/EnkhjinTs/mobile-app.git
cd mobile-app
flutter pub get
Copy-Item env.example.json env.json   # TMDB key-гээ бичнэ
```

### Өөрчлөлт оруулах

```powershell
git checkout main
git pull origin main
git checkout -b feature/oorchlolt-ner
# ... код бичих ...
git add .
git commit -m "Юу хийснээ товч бичнэ"
git push -u origin feature/oorchlolt-ner
```

GitHub дээр **Compare & pull request** → өөр гишүүнээр шалгуулаад → **Merge**. `main` дээр шууд push хийхгүй.

Push хийхээс өмнө `git status` ажиллуулж `env.json` жагсаалтад байхгүй эсэхийг шалгаарай.

---

## Түгээмэл алдаа

| Алдаа | Шийдэл |
|---|---|
| `TMDB API key олдсонгүй` | `env.json` байгаа эсэх, F5-аар (эсвэл `--dart-define-from-file=env.json`-тэй) ажиллуулсан эсэх |
| `TMDB API key буруу байна` | v3 **API Key**-г хуулсан эсэх (Read Access Token биш) |
| Сэтгэгдэл: `Movie API-тай холбогдож чадсангүй` | `npm run dev` асаалттай эсэх, `MOVIE_API_URL` зөв эсэх |
| Түүх, түрээс хадгалагдахгүй | `firestore.rules`-ийн агуулгыг Firebase Console → Firestore → Rules дээр publish хийсэн эсэх |

Киноны мэдээлэл: [TMDB](https://www.themoviedb.org). This product uses the TMDB API but is not endorsed or certified by TMDB.
