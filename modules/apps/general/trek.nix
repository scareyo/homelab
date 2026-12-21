{
  flake.modules.apps.trek = { lib, ... }: let
    namespace = "trek";
    project = "general";
    charts.trek = {
      repo = "https://chart.liketrek.com";
      chart = "trek";
      version = "5.3.0";
      chartHash = "sha256-hDg3NowORrXiLHQ+EXRKOAgzvq+aeBXPX5KRKRQ9Uzo=";
    };
    chart = lib.mapAttrs (_: lib.helm.downloadHelmChart) charts;
  in {
    applications.trek = {
      inherit namespace project;

      createNamespace = true;

      helm.releases.trek = {
        chart = chart.trek;
        values = {
          env = {
            APP_URL = "https://trek.vegapunk.cloud";
            ALLOWED_ORIGINS = "https://trek.vegapunk.cloud";
            TRUST_PROXY = "1";
            FORCE_HTTPS = "true";
            OIDC_ONLY = "true";
            OIDC_DISPLAY_NAME = "Pocket ID";
            OIDC_SCOPE = "openid email profile groups";
            OIDC_USERNAME_CLAIM = "preferred_username";
            OIDC_ADMIN_CLAIM = "groups";
            OIDC_ADMIN_VALUE = "trek-admin";
          };
          extraEnvFrom = [ { secretRef.name = "trek-oidc-credentials"; } ];

          database = {
            existingSecret = "trek-db-app";
            existingSecretKey = "uri";
          };

          persistence = {
            data = {
              size = "2Gi";
              storageClassName = "ceph-block";
            };
            uploads = {
              size = "8Gi";
              storageClassName = "ceph-block";
            };
          };

          httpRoute = {
            enabled = true;
            hostnames = [ "trek.vegapunk.cloud" ];
            parentRefs = [ { name = "internal"; namespace = "gateway"; } ];
          };
        };
      };

      templates.postgres.trek-db = {};

      templates.backup.daily = {
        restore = true;
        location = "garage";
        schedule = "0 6 * * *"; # At 06:00 daily
        ttl = "48h";            # 2 days
      };

      resources.pocketIDOIDCClients.trek = {
        spec = {
          name = "TREK";
          notes = "Travel planner";
          launchUrl = "https://trek.vegapunk.cloud";
          callbackUrls = [ "https://trek.vegapunk.cloud/api/auth/oidc/callback" ];
          allowedUserGroups = [ { name = "trek-user"; } { name = "trek-admin"; } ];
          secret = {
            keys.issuerUrl = "OIDC_ISSUER";
            keys.clientID = "OIDC_CLIENT_ID";
            keys.clientSecret = "OIDC_CLIENT_SECRET";
          };
        };
      };

      resources.pocketIDUserGroups.trek-user = {};
      resources.pocketIDUserGroups.trek-admin = {};

      resources.agentgatewayPolicies.trek.spec = {
        targetRefs = [
          { group = "gateway.networking.k8s.io"; kind = "HTTPRoute"; name = "trek"; }
        ];
        traffic.transformation.request.set = [ { name = "x-forwarded-proto"; value = "request.scheme"; } ];
      };
    };
  };
}
