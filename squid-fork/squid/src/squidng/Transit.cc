/*
 * squid-ng Transit-Modul
 *
 * Der interne Datenpfad zwischen decryptor und encryptor ist HTTP/1.1
 * cleartext ueber TCP. Diese Datei kapselt die Squid-Fork-spezifischen
 * Regeln fuer den dedizierten Transit-cache_peer.
 */

#include "squid.h"
#include "CachePeer.h"
#include "HttpHeader.h"
#include "squidng/Transit.h"

#include <cstring>

const char *SquidNg::TransitPeerName = "squid-ng-encrypt";

bool
SquidNg::IsTransitPeer(const CachePeer *peer)
{
    if (!peer)
        return false;

    if (!peer->name)
        return false;

    return std::strcmp(peer->name, TransitPeerName) == 0;
}

void
SquidNg::ApplyTransitRequestHeaderPolicy(HttpHeader &header)
{
    /*
     * Fuer IDS/IPS-Sichtbarkeit soll der Zielserver nach Moeglichkeit
     * unkomprimierte Bodies liefern. Erzwingen koennen wir das nur als
     * Request-Praeferenz; unerwartete komprimierte Responses bleiben ein
     * separater Dekompressions-Meilenstein.
     */
    header.delById(Http::HdrType::ACCEPT_ENCODING);
    header.putStr(Http::HdrType::ACCEPT_ENCODING, "identity");

    /*
     * Der erste Fork-Schnitt bleibt absichtlich nicht-persistent. Damit
     * entspricht der Transit der Python-Referenzimplementierung und vermeidet
     * Pipelining-/Pooling-Mehrdeutigkeiten im IDS-Pfad.
     */
    header.delById(Http::HdrType::CONNECTION);
    header.putStr(Http::HdrType::CONNECTION, "close");

    /*
     * Upgrade/WebSocket ist im MVP verboten. Transfer-Encoding wird hier
     * bewusst nicht per Header-only-Policy entfernt. Squids HTTP-Pfad darf
     * Transfer-Encoding nur dann in Content-Length umsetzen, wenn der Body
     * tatsaechlich dechunked wurde. Unbekannte Body-Laengen werden im
     * Send-Pfad fail-closed behandelt.
     */
    header.delById(Http::HdrType::UPGRADE);
}
