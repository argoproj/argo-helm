"""Check the five scrape paths in the Argo CD metrics CI fixture."""
import sys

import yaml


def selected(objects, selector):
    return [name for name, obj in objects.items()
            if selector and selector.items() <= obj["metadata"].get("labels", {}).items()]


resources = [r for r in yaml.safe_load_all(sys.stdin) if r and r["metadata"].get("namespace") == "argocd"]
monitors = [r for r in resources if r["kind"] == "ServiceMonitor"]
services = {r["metadata"]["name"]: r for r in resources if r["kind"] == "Service"}
pods = {r["metadata"]["name"]: r["spec"]["template"] for r in resources
        if r["kind"] in ("Deployment", "StatefulSet")}

if len(monitors) != 5:
    sys.exit(f"Expected 5 ServiceMonitors, found {len(monitors)}")

for monitor in monitors:
    name, spec = monitor["metadata"]["name"], monitor["spec"]
    service = name + "-metrics"
    labels = spec.get("selector", {}).get("matchLabels")
    namespaces = spec.get("namespaceSelector", {}).get("matchNames", ["argocd"])
    if namespaces != ["argocd"] or selected(services, labels) != [service]:
        sys.exit(f"{name}: expected the monitor to select only {service}")
    svc = services[service]["spec"]
    if selected(pods, svc.get("selector")) != [name]:
        sys.exit(f"{name}: {service} does not select the expected Pod template")
    if len(spec.get("endpoints", [])) != 1:
        sys.exit(f"{name}: expected one metrics endpoint")
    endpoint = spec["endpoints"][0].get("port")
    ports = [p for p in svc["ports"] if p.get("name") == endpoint]
    if len(ports) != 1:
        sys.exit(f"{name}: expected one Service port named {endpoint}")
    target = ports[0].get("targetPort", ports[0]["port"])
    containers = pods[name]["spec"]["containers"]
    metrics = [p for c in containers for p in c.get("ports", []) if p.get("name") == "metrics"]
    if not any(target in (p["name"], p["containerPort"]) for p in metrics):
        sys.exit(f"{name}: targetPort {target} does not match the metrics container port")
