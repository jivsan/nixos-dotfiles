{ ... }:
{
  security.acme = {
    acceptTerms = true;

    defaults = {
      email = "chrsol3@gmail.com";
      dnsProvider = "cloudflare";
      # lego waits until cloudflare's own nameservers serve the challenge (26.11 split dnsPropagationCheck)
      dnsAuthoritativePropagationCheck = true;
    };

    certs."oryxserver.org" = {
      domain = "oryxserver.org";
      extraDomainNames = [ "*.oryxserver.org" ];
      group = "traefik";

      # cloudflare dns token; set on the cert, not in defaults, that's more reliable
      environmentFile = "/var/lib/secrets/cloudflare-dns-token";
    };
  };

  users.groups.traefik = { };
}
