# Train Board

Walk into a station, see every train arriving and leaving, with time and platform.

| Part | Tech | Folder |
|---|---|---|
| App | Flutter | `mobile/` |
| API | Spring Boot 3, Java 21, H2 | `backend/` |

## First time: get the data

Stations ship with the repo. The train timetable (about 97 MB) is downloaded once:

```bash
./scripts/fetch-data.sh
```

It saves `trains.json` and `schedules.json` into `backend/data/` (not in git).
Source: DataMeet Indian Railways data (https://github.com/datameet/railways), CC0 license, collected around 2016.

## Live data (RailRadar)

Current timetable, platforms, run days, coach order and live delay come from the [RailRadar](https://railradar.in/docs) API.
It is optional. Without a key the app uses the old 2016 timetable files.

1. Get a key from RailRadar.
2. Copy `backend/config.example/application.properties` to `backend/config/application.properties` and put the key in it.
   You can also set the `RAILRADAR_API_KEY` environment variable. `backend/config/` is ignored by git. Never commit the key.
3. Start the backend from the `backend` folder, so it finds `config/`.

The free sandbox plan allows only 100 calls a month. The backend protects it:

| Protection | Setting |
|---|---|
| Timetable answers are kept for 24 hours, live status for 2 minutes | `railradar.timetable-cache-minutes`, `railradar.live-cache-minutes` |
| Stops calling after 90 calls in a month. The count is saved in `backend/data/railradar-usage.properties` | `railradar.monthly-budget` |
| Pauses for a minute after a "too many requests" answer | built in |
| Falls back to the old data if anything fails | built in |

Only train details and live status use RailRadar. Station boards, trips and search still use the old files.

## Run the backend

```bash
cd backend
mvn spring-boot:run
```

Runs on `http://localhost:8081`. Startup imports about 9000 stations and 5000 trains (around 10 seconds).

### Where data comes from

| Data | Source | Hardcoded in Java? |
|---|---|---|
| Stations (about 9000) | `backend/src/main/resources/data/stations.json`, imported by `StationDataLoader` | No |
| Trains and timetable (about 5000) | `DatameetTimetableSource` reads `backend/data/*.json` | No |
| Demo trains | `SampleTimetableSource`, only with `app.timetable.source=sample` | Demo only |
| Popular stations | Counted from the data (most real halts) | No |

If the train files are missing, the app still starts, with stations but no trains.

### Known limits of this data

| Limit | Why |
|---|---|
| Timetable is from about 2016 | New trains and changed times are missing |
| No platform numbers | Not in the source. The app hides platform when unknown |
| No run days | Not in the source. Every train shows on every day |
| Pass-through stations | The source lists every station a train goes through. Same arrival and departure time means it does not stop. The board marks these "Passes" |
| No live delay | Needs a live API |

| Endpoint | Use |
|---|---|
| `GET /api/stations?q=pun` | Search stations |
| `GET /api/stations/nearby?lat=19.2&lng=73.1&limit=3` | Closest stations |
| `GET /api/stations/{code}/board?date=2026-10-26&hours=3` | Trains at a station. Today: next N hours. Other date: whole day |
| `GET /api/trains/{number}` | Route, halts, platforms and run days. `source` says `RAILRADAR` or `TIMETABLE_2016` |
| `GET /api/trains/{number}/live` | Live delay and position. `available` is false when live data is off or used up |
| `GET /api/trains?q=queen` | Search trains by number or name |
| `GET /api/trips?from=PUNE&to=CSMT&date=2026-10-26` | Trains between two stations |

### Plug in newer train data

The app reads timetables through `TimetableSource` (`backend/.../source/`).
Write a new implementation that calls a live train API (keep the API key in config, never in code),
then select it with `app.timetable.source`.

## Run the app

```bash
cd mobile
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8081
```

Android emulator works with the default URL. Real phone: use your PC IP in `API_BASE_URL`.

## Code structure

Feature-first, same idea as a BookMyShow style app:

```
mobile/lib/
  core/        config, network (with offline cache), theme (light/dark), l10n (en/hi/mr),
               settings, services, shared widgets, utils
  features/
    splash/    intro animation
    home/      hero, nearby, plan trip, favourites
    search/    stations and trains
    station/   data (models, repositories, local)
    board/     date strip, next-train countdown, platforms view
    trip/      station to station
    train/     route timeline, run days, share
    favorites/ hearted trains
```

## Features that work without live data

| Feature | How |
|---|---|
| Where is my train | Estimated from the timetable and the clock. Not GPS, no delays |
| Wake me before my stop | In-app alert (vibration and a message). Works only while the app is open |
| Saved trips, return trip, My journeys | Stored on the phone |
| Fastest / earliest, time of day filter | Done in the app |
| Connecting trains | One change, 20 minutes to 6 hours at the change station |
| Crowd reports and ratings | Anonymous, one device id per install, kept in memory (reset when the backend restarts). Easy to fake, treat as a hint |

## Local and Metro tabs

The app has three tabs: Trains, Local, Metro.
Lines come from `backend/src/main/resources/data/transit.json` (stations in order, first and last train, gap between trains).
That file was written by hand and is approximate. Replace it with official data. Add a city or a line by editing the file.

| Part | How |
|---|---|
| Trains moving on a line | Simulated from the gap between trains. Not live |
| Next trains from a station | Same estimate, with a ticking countdown |
| Both directions | Direction toggle on the line screen |

## Not built yet

Home screen widget, smartwatch, background notifications, voice search, station facilities and maps, lost and found.

## Next steps

- Newer timetable and run days from a live API, behind `TimetableSource`
- Live delay status
- Platform alert notifications (needs a real device)
- Holidays and special trains
# train
