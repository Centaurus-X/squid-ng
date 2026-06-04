/*
 * squid-ng Transit-Modul
 *
 * Diese Schnittstelle ist bewusst klein: Squid bleibt fuer die normale
 * Proxy-Logik verantwortlich, waehrend squid-ng nur den dedizierten
 * Klartext-Transit-Peer markiert und dessen Header-Vertrag erzwingt.
 */

#ifndef SQUID_SRC_SQUIDNG_TRANSIT_H
#define SQUID_SRC_SQUIDNG_TRANSIT_H

class CachePeer;
class HttpHeader;

namespace SquidNg
{

/// Name des internen cache_peer, der auf squid-ng-encrypt zeigt.
extern const char *TransitPeerName;

/// Prueft, ob ein ausgewaehlter Squid-peer der squid-ng-Klartext-Transit ist.
bool IsTransitPeer(const CachePeer *peer);

/// Erzwingt die Header-Grenzen fuer den HTTP/1.1-Klartext-Transit.
void ApplyTransitRequestHeaderPolicy(HttpHeader &header);

} // namespace SquidNg

#endif /* SQUID_SRC_SQUIDNG_TRANSIT_H */
