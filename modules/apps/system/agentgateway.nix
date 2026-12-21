{
  flake.modules.apps.agentgateway = { generators, lib, ... }: let
    namespace = "agentgateway-system";
    project = "system";
    charts.agentgateway = {
      repo = "oci://cr.agentgateway.dev/charts";
      chart = "agentgateway";
      version = "v1.7.0";
      chartHash = "sha256-gM40E41L81kGNx0snz2DYJBoPh2fzMXzzlzHv+2EbfA=";
    };
    charts.agentgateway-crds = {
      repo = "oci://cr.agentgateway.dev/charts";
      chart = "agentgateway-crds";
      version = "v1.8.1";
      chartHash = "sha256-ByfX1oNNsI+hIyiDKTsKH4050YtMcw5zWq92CJOa0kw=";
    };
    chart = lib.mapAttrs (_: lib.helm.downloadHelmChart) charts;
  in {
    nixidy.applicationImports = [
      (generators.fromChartCRDModule {
        chart = chart.agentgateway-crds;
        name = "agentgateway";
        kindFilter = [ "AgentgatewayPolicy" ];
      })
    ];

    applications.agentgateway = {
      inherit namespace project;

      createNamespace = true;

      syncPolicy.syncOptions.serverSideApply = true;

      helm.releases.agentgateway = {
        chart = chart.agentgateway;
      };

      helm.releases.agentgateway-crds = {
        chart = chart.agentgateway-crds;
      };
    };
  };
}
