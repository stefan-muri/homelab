# Google Search Console, Domain property for procleangmbh.at (covers www and
# the apex). Keep the record: Google re-checks it and drops the verification
# when it is gone. TXT content keeps the quotes Cloudflare stores it with.
resource "cloudflare_dns_record" "google_site_verification_proclean" {
  zone_id = data.cloudflare_zone.proclean.id
  name    = "procleangmbh.at"
  type    = "TXT"
  content = "\"google-site-verification=iC574LypWU_XDmDCLPbpJS4Wk3u38a-tTw82xI7ARj0\""
  ttl     = 1
  proxied = false
  comment = "Google Search Console, managed by OpenTofu"
}
