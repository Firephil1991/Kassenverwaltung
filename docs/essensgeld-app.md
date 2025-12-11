# Essensgeld-App: Konzept und Architektur

Dieses Dokument beschreibt eine mögliche Umsetzung einer iOS- und Android-App, mit der du das Essensgeld-Guthaben deiner Mannschaft verwalten kannst. Ziel ist es, die bisherige Google-Sheets-Lösung zu ersetzen und alle relevanten Funktionen (Tage/Events anlegen, Teilnehmer markieren, Beträge abziehen und Guthaben aufladen) bequem mobil abzubilden.

## Zielgruppen und Rollen
- **Administrator (du)**: Legt Essentage an, definiert den Basisbetrag, sieht Gesamtübersichten, nimmt Guthaben-Aufladungen entgegen, kann Korrekturen buchen.
- **Spieler/Kollegen**: Sehen ihr persönliches Guthaben, ihre Historie und kommende Essenstermine. Optional können sie sich selbst an- bzw. abmelden, wenn du das freigibst.

## Kernfunktionen
1. **Essentage/Events anlegen**
   - Datum, Beschreibung und Standardbetrag pro Person definieren.
   - Optional: variabler Betrag pro Person, falls jemand mehr/weniger zahlt.
2. **Teilnehmer markieren**
   - Liste aller Spieler anzeigen; per Checkbox markieren, wer mitisst.
   - Direktbetrag pro Person editierbar (z. B. Sonderpreise, Rabatte).
3. **Automatischer Guthabenabzug**
   - Beim Speichern des Essentags werden die definierten Beträge vom Guthaben der markierten Spieler abgezogen.
   - Buchungen werden protokolliert, um eine nachvollziehbare Historie zu haben.
4. **Guthaben aufladen**
   - Admin wählt Spieler, Betrag und Zahlungsart (Bar, Überweisung etc.) aus.
   - Aufladung erhöht das Guthaben und erzeugt einen Buchungseintrag.
5. **Übersicht und Historie**
   - Spieler-spezifische Ansicht: aktuelles Guthaben, letzte Buchungen, zukünftige Essenstermine.
   - Admin-Übersicht: Gesamtsaldo, offene Posten, Liste aller Buchungen mit Filter (Datum, Spieler, Typ).
6. **Benachrichtigungen (optional)**
   - Push-Nachrichten vor einem Essenstag zur Erinnerung.
   - Info bei geringem Guthaben.

## Technische Basis
- **Framework**: Flutter (ein Code-Basis für iOS & Android, gute UI-Performance).
- **Backend**: Supabase (PostgreSQL + Auth + Storage + Edge Functions) oder Firebase (Auth + Firestore). Beide bieten E-Mail/Passwort-Login, Social-Logins und Realtime-Updates.
- **Auth-Modell**: E-Mail/Passwort; Administrator-Flag in der Benutzertabelle; optional Magic Links.
- **Deployment**: iOS TestFlight + Android Beta (Google Play Internal Testing).

## Datenmodell (Beispiel für Supabase/PostgreSQL)
- **users**
  - `id`, `email`, `display_name`, `is_admin`, `created_at`
- **balances**
  - `user_id (PK/FK)`, `current_balance_cents`
- **transactions** (Historie)
  - `id`, `user_id`, `type` (`CHARGE`, `TOP_UP`, `ADJUSTMENT`), `amount_cents` (negativ = Abbuchung), `description`, `reference_id`, `created_at`
- **meal_events**
  - `id`, `date`, `title`, `default_amount_cents`, `notes`, `created_by`
- **meal_participants**
  - `id`, `meal_event_id (FK)`, `user_id (FK)`, `amount_cents`, `status` (`CONFIRMED`, `SKIPPED`, `PENDING`)

Die Beträge werden in **Cent** gespeichert, um Rundungsfehler zu vermeiden. `transactions.reference_id` kann auf `meal_events.id` verweisen, um Abbuchungen nachvollziehen zu können.

## Geschäftslogik
- Beim Anlegen eines Essentags:
  1. Event speichern.
  2. Für jede markierte Person `meal_participants`-Eintrag erzeugen.
  3. Pro Teilnehmer `transactions`-Eintrag mit negativem Betrag anlegen und `balances.current_balance_cents` aktualisieren (per DB-Function/Transaction, damit alles atomar ist).
- Bei Guthaben-Aufladung:
  - `transactions`-Eintrag mit positivem Betrag; `balances` hochzählen.
- Bei Korrekturen:
  - `transactions`-Eintrag mit Typ `ADJUSTMENT` und entsprechendem Vorzeichen.

## Migration von Google Sheets
1. CSV-Export der aktuellen Tabelle pro Monat.
2. Einmaliges Import-Skript (z. B. kleines Dart- oder Node.js-Script), das
   - Spieler anlegt,
   - den jeweiligen Saldo berechnet,
   - historische Buchungen optional importiert (oder nur Startguthaben setzt).
3. Abgleich testen, dann produktiv gehen.

## App-Design (Screens)
- **Login/Onboarding**
- **Dashboard** (Saldo, Warnung bei niedrigem Guthaben, nächste Essenstermine)
- **Essentag-Detail** (Teilnehmerliste mit Checkboxes und Beträgen)
- **Transaktions-Historie** (Filter nach Typ/Datum)
- **Admin-Bereich**
  - Essentage anlegen/bearbeiten
  - Guthaben aufladen
  - Manuelle Korrekturen

## Offline & Fehlerfälle
- Lokales Caching mit automatischem Re-Sync bei Netz.
- Optimistic Updates (Balance-Update sofort anzeigen, serverseitig verifizieren).
- Konfliktlösung: serverseitige Transaktionen verhindern doppelte Abbuchungen; Client zeigt Warnungen bei Fehlschlägen.

## Sicherheit und Berechtigungen
- Row-Level Security (Supabase) oder Firestore Security Rules:
  - Spieler dürfen nur ihre eigenen Daten lesen.
  - Admin darf alles lesen/schreiben.
- Eingaben serverseitig validieren (z. B. Edge Function), um fehlerhafte oder doppelte Buchungen zu vermeiden.

## Tests & Monitoring
- Unit-Tests für Berechnungslogik (Saldo, Transaktionen).
- Integrationstests für Buchungs-Flows (Event anlegen, Teilnehmer markieren, Guthaben abziehen).
- E2E-Tests mit Flutter Integration Test.
- Crashlytics/ Sentry für Fehlerberichte.

## MVP-Fahrplan
1. Auth + Nutzerlisten + Startguthaben
2. Essentage anlegen & Teilnehmer markieren; automatischer Abbuchungsflow
3. Guthaben-Aufladung
4. Historie & Filter
5. Push-Benachrichtigungen & Offline-Optimierungen (optional)

Mit diesem Setup kannst du die bestehende Google-Sheets-Struktur ablösen und alle Kernprozesse bequem auf dem Smartphone abbilden.
