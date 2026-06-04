# Query-String Fix 2026-06-04

## Problem

Im squid-ng Testaufbau wurden mehrere HTTPS-Subrequests mit Query-String beim Origin falsch angefordert. Aus einem korrekten Origin-Form-Ziel wie:

```text
/css2?family=Roboto
```

wurde im weitergeleiteten Origin-Request:

```text
/css2%3Ffamily=Roboto
```

Das bricht moderne Seitenbestandteile, weil der Origin den Query-Delimiter nicht mehr als Query erkennt. Beobachtet wurde das u. a. bei Google Fonts, Heise-Bildern, Wetter-/Ad-Subrequests und sehr wahrscheinlich bei signierten YouTube-`googlevideo.com/videoplayback?...` URLs.

## Ursache

Squid speichert in `AnyP::Uri::path_` aktuell Pfad und Query gemeinsam. `AnyP::Uri::absolutePath()` hat diesen kombinierten String komplett mit dem Pfad-Zeichensatz encodiert. Im Pfad-Zeichensatz ist `?` nicht erlaubt, daher wurde der Query-Delimiter korrekt fuer einen Pfad, aber falsch fuer eine Origin-Form-URI zu `%3F` encodiert.

## Fix

`AnyP::Uri::absolutePath()` trennt nun am ersten `?`:

- der Pfadanteil wird weiter mit `PathChars()` encodiert,
- das erste `?` bleibt als Delimiter erhalten,
- der Query-Anteil wird mit `QueryChars()` encodiert.

Dadurch bleibt `?` als Query-Delimiter erhalten, waehrend unsichere Zeichen in Pfad und Query weiterhin percent-encodiert werden.

## Regressionstest

Der Release enthaelt einen statischen Regressionstest:

```text
tests/test_squid_fork_contract.py::test_squid_fork_preserves_query_delimiter_in_origin_form
```

Manueller Live-Test nach Installation:

```bash
curl -k -x http://192.168.0.236:3128 https://fonts.googleapis.com/css2?family=Roboto
```

Erwartung:

```text
HTTP 200
Content-Type: text/css
Body enthaelt @font-face
```

Vor dem Fix kam ueber den Proxy eine Google-404-HTML-Seite zurueck.
