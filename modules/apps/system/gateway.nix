{
  flake.modules.apps.gateway = { generators, pkgs, ... }: let
    namespace = "gateway";
    project = "system";
  in {
    nixidy.applicationImports = [
      (generators.fromCRDModule {
        name = "gateway-api";
        src = pkgs.fetchFromGitHub {
          owner = "kubernetes-sigs";
          repo = "gateway-api";
          rev = "v1.6.1";
          hash = "sha256-Hq3vaCQRSRFjya76qRYw4/BcH00Wu5wE6UQACrjKJSk=";
        };
        crdFiles = [
          "config/crd/standard/gateway.networking.k8s.io_gateways.yaml"
          "config/crd/standard/gateway.networking.k8s.io_httproutes.yaml"
        ];
      })
    ];

    applications.gateway = {
      inherit namespace project;

      createNamespace = true;

      templates.backup.weekly = {
        restore = true;
        schedule = "0 6 * * 1"; # At 06:00 on Monday
        ttl = "360h";           # 15 days
        additionalResources = [ "certificate" ];
      };

      resources.gateways.internal = {
        metadata = {
          annotations = {
            "cert-manager.io/cluster-issuer" = "letsencrypt-production";
          };
        };
        spec = {
          gatewayClassName = "agentgateway";
          infrastructure.annotations."lbipam.cilium.io/ips" = "10.10.21.11";
          listeners = [
            {
              protocol = "HTTPS";
              port = 443;
              name = "cloud-vegapunk-apps-https";
              hostname = "*.vegapunk.cloud";
              allowedRoutes = {
                namespaces.from = "All";
                kinds = [
                  { kind = "HTTPRoute"; }
                ];
              };
              tls = {
                mode = "Terminate";
                certificateRefs = [
                  {
                    name = "cloud-vegapunk-apps-tls";
                  }
                ];
              };
            }
          ];
        };
      };
    };
  };
}
