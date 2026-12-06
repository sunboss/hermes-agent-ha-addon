"""Unified Ingress & Dashboard Patch for Hermes Agent HA Add-on.

Consolidates all web_server_dashboard.py and Vite bundle patches in one place:
1. Places `bootstrap_script` at the top of `<head>` so `window.__HERMES_BASE_PATH__` is defined before any ES module executes.
2. Injects `navigator.locks` polyfill for sandboxed Home Assistant Ingress iframes.
3. Injects `history.pushState` / `replaceState` guard to keep trailing slash (`/api/hassio_ingress/<token>/?profile=default`), preventing Ingress 404 on browser reload.
4. Patches Vite's `Xt()` dynamic asset path builder in `react-vendor-*.js` to prepend `window.__HERMES_BASE_PATH__`, resolving 404s on lazy chunks (`ChatPage`) and dynamic CSS (`xterm`).
"""

from __future__ import annotations
import glob
import pathlib
import re
import sys


def patch() -> int:
    # 1. Patch web_server_dashboard.py
    dash_path = pathlib.Path("/opt/hermes/hermes_cli/web_server_dashboard.py")
    if dash_path.exists():
        content = dash_path.read_text(encoding="utf-8")

        # 1a. Move bootstrap_script injection to <head> top
        old_head = 'html = html.replace("</head>", f"{bootstrap_script}</head>", 1)'
        new_head = 'html = html.replace("<head>", f"<head>{bootstrap_script}", 1) if "<head>" in html else html.replace("</head>", f"{bootstrap_script}</head>", 1)'
        if old_head in content:
            content = content.replace(old_head, new_head, 1)

        # 1b. Inject navigator.locks polyfill, vite:preloadError handler & trailing-slash history proxy
        # Preserve upstream bootstrap_script (including surface_js / theme_bootstrap in v0.23.6+)
        if "replaceState" not in content:
            anchor = "        if prefix:\n            # Rewrite absolute asset URLs"
            fallback_anchor = "        theme_bootstrap = _render_active_theme_bootstrap_css()"
            shim_code = (
                "        ingress_shim = (\n"
                "            \"<script>\"\n"
                "            \"if(!navigator.locks){navigator.locks={request:function(n,o,c){var fn=typeof o==='function'?o:c;return Promise.resolve(fn?fn({name:n}):null);}};} \"\n"
                "            \"window.addEventListener('vite:preloadError',function(e){e.preventDefault();}); \"\n"
                "            \"(function(){var b=window.__HERMES_BASE_PATH__;if(b){['pushState','replaceState'].forEach(function(m){var orig=history[m];history[m]=function(s,t,u){if(typeof u==='string'&&(u===b||u.indexOf(b+'?')===0)){u=b+'/'+u.slice(b.length);}return orig.call(this,s,t,u);};});}})(); \"\n"
                "            \"</script>\"\n"
                "        )\n"
                "        bootstrap_script = bootstrap_script + ingress_shim\n"
            )
            if anchor in content:
                content = content.replace(anchor, shim_code + anchor, 1)
            elif fallback_anchor in content:
                content = content.replace(fallback_anchor, shim_code + fallback_anchor, 1)

        dash_path.write_text(content, encoding="utf-8")
        print("[ingress_chunk_path] Patched web_server_dashboard.py successfully.")

    # 2. Patch Vite/Rolldown dynamic asset path builder across web_dist/assets/*.js
    xt_pattern = re.compile(r'([A-Za-z_$][\w$]*)=function\((\w+)\)\{return([`\'"])/\3\+\2\}')
    for fpath in glob.glob("/opt/hermes/hermes_cli/web_dist/assets/*.js"):
        p = pathlib.Path(fpath)
        c = p.read_text(encoding="utf-8")
        if "__HERMES_BASE_PATH__" in c:
            continue
        new_c, count = xt_pattern.subn(
            r'\1=function(\2){let _b=(typeof window<"u"&&window.__HERMES_BASE_PATH__)||"";return(_b?_b.replace(/\/+$/,""):"")+"/"+(\2).replace(/^\/+/,"")}',
            c,
            count=1,
        )
        if count > 0:
            p.write_text(new_c, encoding="utf-8")
            print(f"[ingress_chunk_path] Patched Vite dynamic chunk helper in {p.name}.")

    return 0


if __name__ == "__main__":
    sys.exit(patch())
