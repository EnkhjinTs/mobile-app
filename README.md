# KinoGo — кино үзэх мобайл апп

Мобайл программчлалын хичээлийн багийн төсөл. Flutter дээр бичсэн.

- **Firebase Authentication** — имэйлээр бүртгүүлэх, нэвтрэх, нууц үг сэргээх
- **Cloud Firestore** — хэрэглэгч бүрийн үзсэн киноны түүх, демо түрээс, сарын багц
- **TMDB API** — кино болон олон ангит цуврал; Монгол кино, Солонгос цуврал хэсэг; улс, төрлөөр шүүх; хайлт, трейлер
- **Манай Movie API** (`server/` хавтас, Node.js + Express) — кинонд сэтгэгдэл, үнэлгээ үлдээх
- Трейлерийг апп дотор тоглуулах, цувралын улирал, ангиуд
- Хадгалах (watchlist), демо сарын багц, түрээс (★7.0+ кино багцад багтана)
- Сэтгэгдэл бичих, засах, устгах (өөрсдийн API-аар бүрэн CRUD)
- Профайлын зураг камер эсвэл галерейгаас, харанхуй/цайвар горим
- Өргөн дэлгэцэнд дээд цэс + том слайдер, утсанд доод цэс

## Хавтасны бүтэц

```
server/                         # Манай Movie API (Node.js)
├── src/index.js                # Endpoint-ууд
├── src/db.js                   # data/db.json-д хадгална
└── src/validate.js             # Шалгалт, хуудаслалт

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
│   ├── rental_service.dart     # Firestore: түрээс, багц
│   └── watchlist_service.dart  # Firestore: хадгалсан кино
├── screens/                    # home, browse (кино/цуврал), search, plan, profile, login, movie_page
└── widgets/                    # hero_carousel, movie_card, filter_bar, save_button, reviews_section ...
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
  "TMDB_API_KEY": "таны_key"
}
```

`env.json` нь `.gitignore`-д байгаа тул GitHub руу орохгүй. Key-гээ багийнхандаа чатаар өгнө.

**Firestore Rules:** Firebase Console → Firestore Database → Rules таб руу орж `firestore.rules` файлын агуулгыг тавиад **Publish** дарна.

**Ажиллуулах:** VS Code дээр **F5** (`.vscode/launch.json` нь `env.json`-ийг автоматаар уншина). Терминалаар бол:

```powershell
flutter run --dart-define-from-file=env.json
```

### Апп-ын дүрс, нээгдэх дэлгэц

Лого `assets/icon/` хавтсанд байгаа. Анх удаа эсвэл лого солисны дараа нэг удаа:

```powershell
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

### Тест

```powershell
flutter test            # Flutter: модел, карт, шүүлтүүрийн тестүүд
cd server; npm test     # Movie API: endpoint-уудын тест
```

### Movie API сервер (сэтгэгдэл)

Сэтгэгдэл хэсэг манай өөрсдийн API-г дууддаг. Node.js 18+ хэрэгтэй, мэдээллийн сан суулгах шаардлагагүй (өгөгдөл `server/data/db.json`-д хадгалагдана). **Тусдаа терминал** дээр:

```powershell
cd server
npm install      # анх удаа л
npm start
```

`KinoGo Movie API ажиллаж байна` гэж гарвал болсон. Шалгах: хөтчөөр http://localhost:5000/health нээхэд `{"status":"ok",...}` гарна. Апп ажиллаж байх хугацаанд энэ терминалыг хаахгүй.

Апп хаягаа өөрөө сонгоно: Android эмулятор → `http://10.0.2.2:5000`, Chrome → `http://localhost:5000`. **Жинхэнэ утсаар** ажиллуулбал утас, компьютер нэг Wi-Fi-д байх ёстой; `ipconfig`-оор компьютерийн IPv4-ийг олоод `env.json`-д нэмнэ:

```json
{
  "TMDB_API_KEY": "таны_key",
  "MOVIE_API_URL": "http://192.168.x.x:5000"
}
```

| Method | Хаяг | Үйлдэл |
|---|---|---|
| GET | `/health` | Сервер ажиллаж байгаа эсэх |
| GET / POST | `/genres` | Төрлүүд / шинэ төрөл |
| GET / POST | `/movies?q=&minYear=&maxYear=` | Кино хайх / нэмэх |
| GET / DELETE | `/movies/{id}` | Киноны дэлгэрэнгүй (сэтгэгдлийн тоотой) / устгах |
| GET / POST | `/movies/{id}/reviews` | Сэтгэгдлүүд / шинэ сэтгэгдэл (`rating` 1–5, `authorName`, `comment`) |
| PATCH / DELETE | `/reviews/{id}` | Сэтгэгдэл засах / устгах |

Жагсаалтууд `?page=1&limit=10` (limit ≤ 50) хуудаслалттай, алдаа `{"message": "...", "field": "..."}` хэлбэрээр буцна.

TMDB-ийн кино манай API-д нэр, оноороо холбогдоно. Тухайн кино манай санд байхгүй бол анхны сэтгэгдэл бичих үед `POST /movies`-оор автоматаар нэмэгдэнэ.

---

## 2. Багаар ажиллах

Repo: https://github.com/EnkhjinTs/mobile-app

Код `main` branch дээр байгаа. Гишүүн бүр өөрийн хэсгээ branch дээр сайжруулж, pull request-ээр нэгтгэнэ.

| Хэсэг | Файлууд |
|---|---|
| Firebase (нэвтрэлт, түүх, багц) | `lib/main.dart`, `lib/screens/login_form.dart`, `lib/screens/profile_tab.dart`, `lib/screens/plan_tab.dart`, `lib/services/history_service.dart`, `lib/services/rental_service.dart`, `firestore.rules` |
| TMDB (кино, хайлт, дэлгэрэнгүй) | `lib/config/`, `lib/models/movie.dart`, `lib/services/tmdb_service.dart`, `lib/screens/home_tab.dart`, `lib/screens/search_tab.dart`, `lib/screens/movie_page.dart`, `lib/widgets/movie_card.dart`, `lib/widgets/movie_poster.dart` |
| Movie API (сервер + сэтгэгдэл) | `server/`, `lib/models/review.dart`, `lib/services/review_api.dart`, `lib/widgets/reviews_section.dart` |

### Шинэ гишүүн эхлэх

```powershell
git clone https://github.com/EnkhjinTs/mobile-app.git
cd mobile-app
flutter pub get
Copy-Item env.example.json env.json   # TMDB key-гээ бичнэ
cd server; npm install; cd ..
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
| Сэтгэгдэл: `Movie API-тай холбогдож чадсангүй` | `server` хавтсанд `npm start` асаалттай эсэх; `env.json`-д хуучин `MOVIE_API_URL` мөр үлдсэн бол устгах |
| Түүх, түрээс хадгалагдахгүй | `firestore.rules`-ийн агуулгыг Firebase Console → Firestore → Rules дээр publish хийсэн эсэх |

Киноны мэдээлэл: [TMDB](https://www.themoviedb.org). This product uses the TMDB API but is not endorsed or certified by TMDB.
