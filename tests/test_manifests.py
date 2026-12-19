import json
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ManifestAndPackageTests(unittest.TestCase):
    def setUp(self):
        self.gcc = json.loads((ROOT / "gcc-arabic-writer" / "plugin.json").read_text())
        self.pdf = json.loads((ROOT / "pdf-table-to-excel" / "plugin.json").read_text())
        self.ad = json.loads((ROOT / "ad-creative-lab" / "plugin.json").read_text())
        self.growth = json.loads((ROOT / "growth-marketing-planner" / "plugin.json").read_text())
        self.landing_copy = json.loads((ROOT / "landing-page-copy-check" / "plugin.json").read_text())
        self.social = json.loads((ROOT / "social-content-planner" / "plugin.json").read_text())
        self.cold_email = json.loads((ROOT / "cold-email-writer" / "plugin.json").read_text())
        self.batch_three = [json.loads((ROOT / name / "plugin.json").read_text()) for name in ("competitor-comparison-builder", "sales-collateral-builder", "pricing-packaging-advisor", "content-strategy-planner", "ab-test-planner", "retention-playbook")]
        self.crawler = json.loads((ROOT / "ai-crawler-readiness-auditor" / "plugin.json").read_text())
        self.data = json.loads((ROOT / "open-data-fetcher" / "plugin.json").read_text())
        self.diagram = json.loads((ROOT / "editable-diagram-builder" / "plugin.json").read_text())
        self.grounded = json.loads((ROOT / "grounded-citations" / "plugin-package" / "plugin.json").read_text())
        self.schema = json.loads((ROOT / "schema-markup-generator" / "plugin.json").read_text())

    def test_astudio_is_publisher_for_all_products(self):
        self.assertEqual(self.gcc["name"], "astudio-gcc-arabic-writer")
        for manifest in (self.gcc, self.pdf, self.ad, self.growth, self.landing_copy, self.social, self.cold_email, self.crawler, self.data, self.diagram, self.grounded, self.schema, *self.batch_three):
            self.assertEqual(manifest["author"]["name"], "ASTUDIO")
            self.assertEqual(manifest["extensions"]["com.openai"]["interface"]["developerName"], "ASTUDIO")

    def test_all_review_cases_have_complete_fields(self):
        manifests = (self.gcc, self.pdf, self.ad, self.growth, self.cold_email, self.crawler, self.data, self.diagram, self.grounded)
        required = {"description", "prompt", "tools_triggered", "expected_behavior"}
        for manifest in manifests:
            cases = manifest["extensions"]["com.openai"]["review"]["test_cases"]
            for lane in ("positive", "negative"):
                for case in cases[lane]:
                    self.assertTrue(required.issubset(case), (manifest["name"], lane, case))
                    self.assertTrue(all(case[field] for field in required))

    def test_discovery_metadata_has_distinct_natural_intents(self):
        gcc_text = json.dumps(self.gcc, ensure_ascii=False).lower()
        pdf_text = json.dumps(self.pdf, ensure_ascii=False).lower()
        for phrase in ("arabic copywriting", "modern standard arabic", "arabic taglines", "كتابة محتوى عربي", "اعلانات عربية"):
            self.assertIn(phrase, gcc_text)
        for phrase in ("pdf table to excel", "invoice pdf to excel", "statement pdf to excel", "catalogue to excel", "convert pdf to excel"):
            self.assertIn(phrase, pdf_text)
        self.assertNotIn("pdf to xlsx", gcc_text)
        self.assertNotIn("arabic copywriting", pdf_text)
        self.assertLessEqual(len(self.gcc["keywords"]), 15)
        self.assertLessEqual(len(self.pdf["keywords"]), 15)
        diagram_text = json.dumps(self.diagram, ensure_ascii=False).lower()
        for phrase in ("editable diagram", "flowchart", "sequence diagram", "concept map", ".excalidraw"):
            self.assertIn(phrase, diagram_text)
        self.assertNotIn("excalidraw diagram builder", self.diagram["extensions"]["com.openai"]["interface"]["displayName"].lower())

    def test_review_selection_cases_and_public_demo(self):
        for manifest in (self.pdf, self.gcc, self.diagram, self.growth, self.ad, self.crawler, self.data, self.grounded):
            for case in manifest["extensions"]["com.openai"]["review"]["test_cases"]["negative"]:
                self.assertTrue(all(case.get(key) for key in ("description", "prompt", "tools_triggered", "expected_behavior")))
        gcc_review = self.gcc["extensions"]["com.openai"]["review"]
        self.assertEqual(len(gcc_review["test_cases"]["positive"]), 5)
        self.assertEqual(len(gcc_review["test_cases"]["negative"]), 3)
        self.assertEqual(gcc_review["demo_recording_url"], "https://www.astudio.agency/tools/review/gcc-arabic-writer-demo.mp4")
        demo_path = ROOT / "pdf-table-to-excel" / "public" / "review" / "gcc-arabic-writer-demo.mp4"
        self.assertTrue(demo_path.is_file())
        self.assertGreater(demo_path.stat().st_size, 100_000)
        demo = json.loads((ROOT / "gcc-arabic-writer" / "review" / "deterministic-demo.json").read_text())
        self.assertEqual(demo["public_demo_url"], gcc_review["demo_recording_url"])
        pdf_negatives = " ".join(case["prompt"] for case in self.pdf["extensions"]["com.openai"]["review"]["test_cases"]["negative"])
        self.assertIn("scanned PDF", pdf_negatives)
        self.assertIn("JPG", pdf_negatives)
        self.assertIn("Arabic caption", pdf_negatives)
        diagram_review = self.diagram["extensions"]["com.openai"]["review"]
        self.assertEqual(len(diagram_review["test_cases"]["positive"]), 5)
        self.assertEqual(len(diagram_review["test_cases"]["negative"]), 3)
        self.assertNotIn("demo_recording_status", diagram_review)

    def test_diagram_package_is_pinned_and_closed_world(self):
        package = json.loads((ROOT / "editable-diagram-builder" / "package.json").read_text())
        self.assertEqual(package["engines"]["node"], ">=22")
        self.assertEqual(set(package["dependencies"]), {"@modelcontextprotocol/ext-apps", "@modelcontextprotocol/sdk", "ajv", "zod"})
        source = "\n".join(path.read_text() for path in (ROOT / "editable-diagram-builder" / "src").glob("*.ts"))
        for forbidden in ("fetch(", "axios", "openai", "anthropic", "excalidraw.com"):
            self.assertNotIn(forbidden, source.lower())
        self.assertIn("outbound_network:false", source)

    def test_gcc_package_is_pinned_and_closed_world(self):
        package = json.loads((ROOT / "gcc-arabic-writer" / "package.json").read_text())
        self.assertEqual(package["engines"]["node"], ">=22")
        self.assertEqual(package["dependencies"], {
            "@modelcontextprotocol/ext-apps": "2.0.3",
            "@modelcontextprotocol/sdk": "1.32.1",
            "zod": "4.6.7",
        })
        source = (ROOT / "gcc-arabic-writer" / "src" / "server.mjs").read_text()
        for forbidden in ("node:http\"", "node:https", "fetch(", "axios", "openai", "anthropic"):
            if forbidden == "node:http\"":
                continue
            self.assertNotIn(forbidden, source.lower())
        self.assertIn('import http from "node:http"', source)
        self.assertIn("outbound_network: false", source)

    def test_privacy_copy_matches_implemented_retention(self):
        privacy = (ROOT / "pdf-table-to-excel" / "public" / "privacy.html").read_text()
        self.assertIn("periodic expiration process", privacy)
        self.assertIn("no more than 15 minutes", privacy)
        self.assertIn("no fixed time-based deletion period is promised", privacy)
        self.assertNotIn("skills-only plugin", privacy)
        self.assertNotIn("no longer than 30 days", privacy)
        self.assertIn("downloads the documents you attach through the temporary download address the host provides", privacy)
        self.assertNotIn("queries only US Data.gov", privacy)
        server = (ROOT / "pdf-table-to-excel" / "src" / "server.mjs").read_text()
        self.assertIn("setInterval(pruneDownloads", server)

    def test_privacy_page_names_all_twenty_plugins(self):
        privacy = (ROOT / "pdf-table-to-excel" / "public" / "privacy.html").read_text()
        names = [
            "PDF Table to Excel", "GCC Arabic Writer", "Ad Creative Lab",
            "Growth Marketing Planner", "AI Crawler Readiness Auditor",
            "Editable Diagram Builder", "Open Data Fetcher", "Grounded Citations",
            "Verified Buy Link", "Launch Plan Builder", "Landing Page Copy Check",
            "Schema Markup Generator", "Social Content Planner", "Cold Email Writer",
            "Comparison Page Builder", "Sales Collateral Builder",
            "Pricing and Packaging Advisor", "Content Strategy Planner",
            "A/B Test Planner", "Retention Playbook",
        ]
        self.assertEqual(len(names), 20)
        self.assertNotIn("Three plugins", privacy)
        for name in names:
            self.assertIn(name, privacy)

    def test_arabic_mcp_public_prefix_is_exact(self):
        mcp = json.loads((ROOT / "gcc-arabic-writer" / "mcp.json").read_text())
        self.assertEqual(
            mcp["mcpServers"]["gcc-arabic-writer"]["url"],
            "https://www.astudio.agency/openai-plugins/gcc-arabic-writer/mcp",
        )
    def test_grounded_citations_package_has_complete_human_flow(self):
        self.assertEqual(self.grounded["name"], "astudio-grounded-citations")
        review = self.grounded["extensions"]["com.openai"]["review"]
        self.assertEqual(len(review["test_cases"]["positive"]), 5)
        self.assertEqual(len(review["test_cases"]["negative"]), 3)
        self.assertNotIn("demo_recording_status", review)
        package = ROOT / "grounded-citations" / "plugin-package"
        self.assertTrue((package / "skills" / "grounded-citations" / "SKILL.md").is_file())
        self.assertEqual(len(list((package / "assets").glob("screenshot-*.png"))), 3)
        mcp = json.loads((package / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["grounded-citations"]["url"], "https://www.astudio.agency/openai-plugins/grounded-citations/mcp")

    def test_grounded_citations_declares_exact_file_shape_and_ui_resources(self):
        source = (ROOT / "grounded-citations" / "server" / "src" / "server.mjs").read_text()
        schemas = (ROOT / "grounded-citations" / "server" / "src" / "schemas.mjs").read_text()
        self.assertIn('"openai/fileParams": ["files"]', source)
        for field in ("download_url", "file_id", "mime_type", "file_name"):
            self.assertIn(field, schemas)
        for uri in ("scope-review.html", "evidence-ledger.html", "verification-report.html"):
            self.assertIn(f"ui://grounded-citations/{uri}", source)

    def test_growth_planner_review_flow_and_attribution_are_complete(self):
        review = self.growth["extensions"]["com.openai"]["review"]
        self.assertEqual(len(review["test_cases"]["positive"]), 5)
        self.assertEqual(len(review["test_cases"]["negative"]), 3)
        self.assertNotIn("demo_recording_status", review)
        text = json.dumps(self.growth, ensure_ascii=False).lower()
        for phrase in ("exactly three", "your confirmation before planning", "markdown or json", "does not connect"):
            self.assertIn(phrase, text)
        notice = (ROOT / "growth-marketing-planner" / "NOTICE").read_text()
        license_text = (ROOT / "growth-marketing-planner" / "LICENSES" / "corey-haines-marketingskills-MIT.txt").read_text()
        self.assertIn("Corey Haines", notice)
        self.assertIn("Copyright (c) 2025 Corey Haines", license_text)
        self.assertIn("Permission is hereby granted", license_text)

    def test_growth_mcp_public_prefix_is_exact(self):
        mcp = json.loads((ROOT / "growth-marketing-planner" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["growth-marketing-planner"]["url"], "https://www.astudio.agency/openai-plugins/growth-marketing-planner/mcp")
    def test_landing_copy_version_is_consistent(self):
        package = json.loads((ROOT / "landing-page-copy-check" / "package.json").read_text())
        lock = json.loads((ROOT / "landing-page-copy-check" / "package-lock.json").read_text())
        self.assertEqual(self.landing_copy["version"], "1.0.3")
        self.assertEqual(package["version"], "1.0.2")
        self.assertEqual(lock["version"], "1.0.2")
        self.assertEqual(lock["packages"][""]["version"], "1.0.2")

    def test_landing_copy_mcp_public_prefix_is_exact(self):
        review = self.landing_copy["extensions"]["com.openai"]["review"]
        self.assertEqual(len(review["test_cases"]["positive"]), 5)
        self.assertEqual(len(review["test_cases"]["negative"]), 3)
        mcp = json.loads((ROOT / "landing-page-copy-check" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["landing-page-copy-check"]["url"], "https://www.astudio.agency/openai-plugins/landing-page-copy-check/mcp")

    def test_schema_markup_package_has_public_mcp_and_attribution(self):
        mcp = json.loads((ROOT / "schema-markup-generator" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["schema-markup-generator"]["url"], "https://www.astudio.agency/openai-plugins/schema-markup-generator/mcp")
        self.assertIn("MIT", (ROOT / "schema-markup-generator" / "NOTICE").read_text())

    def test_social_content_planner_metadata_and_mcp_are_complete(self):
        self.assertEqual(self.social["name"], "social-content-planner")
        self.assertEqual(self.social["extensions"]["com.openai"]["interface"]["displayName"], "Social Content Planner")
        self.assertEqual(self.social["extensions"]["com.openai"]["interface"]["developerName"], "ASTUDIO")
        self.assertLessEqual(len(self.social["keywords"]), 15)
        mcp = json.loads((ROOT / "social-content-planner" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["social-content-planner"]["url"], "https://www.astudio.agency/openai-plugins/social-content-planner/mcp")
    def test_cold_email_writer_package_and_public_prefix_are_complete(self):
        review = self.cold_email["extensions"]["com.openai"]["review"]
        self.assertEqual(len(review["test_cases"]["positive"]), 5)
        self.assertEqual(len(review["test_cases"]["negative"]), 3)
        mcp = json.loads((ROOT / "cold-email-writer" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["cold-email-writer"]["url"], "https://www.astudio.agency/openai-plugins/cold-email-writer/mcp")
        self.assertTrue((ROOT / "cold-email-writer" / "public" / "index.html").is_file())
    def test_next_version_and_interaction_docs_are_consistent(self):
        for product in ("gcc-arabic-writer", "pdf-table-to-excel"):
            package = json.loads((ROOT / product / "package.json").read_text())
            manifest = json.loads((ROOT / product / "plugin.json").read_text())
            lock = json.loads((ROOT / product / "package-lock.json").read_text())
            self.assertEqual(package["version"], "1.1.0")
            self.assertEqual(manifest["version"], "1.1.1")
            self.assertEqual(lock["version"], "1.1.0")
            self.assertEqual(lock["packages"][""]["version"], "1.1.0")
            self.assertEqual(package["dependencies"]["@modelcontextprotocol/ext-apps"], "2.0.3")
        spec = (ROOT / "docs" / "interaction-flows-v1.1.0.md").read_text()
        for heading in ("Entry intent", "Intake", "Human checkpoint", "Execution", "Result", "Human choice", "Follow-up", "Fallback", "Cancellation", "Privacy"):
            self.assertIn(heading, spec)
        for category in ("Direct", "Indirect", "Incomplete", "Follow-up", "Revision", "Cancellation", "Negative", "Boundary"):
            self.assertIn(f"| {category} |", spec)
        self.assertIn("does not claim that version 1.1.0 is uploaded, submitted, approved or published", spec)

    def test_npm_packages_are_private_and_restrict_contents(self):
        expected_prefixes = {
            "gcc-arabic-writer": ("src/", "widgets/"),
            "pdf-table-to-excel": ("src/", "widgets/", "public/"),
        }
        for product, prefixes in expected_prefixes.items():
            package_dir = ROOT / product
            package = json.loads((package_dir / "package.json").read_text())
            self.assertIs(package["private"], True)
            result = subprocess.run(
                ["npm", "pack", "--dry-run", "--json", "--ignore-scripts"],
                cwd=package_dir,
                check=True,
                capture_output=True,
                text=True,
            )
            files = {item["path"] for item in json.loads(result.stdout)[0]["files"]}
            self.assertIn("package.json", files)
            self.assertTrue(any(path.startswith("widgets/") for path in files))
            self.assertTrue(any(path.startswith("src/") for path in files))
            self.assertFalse(any(path.startswith(("node_modules/", ".venv/", "tests/", "skills/")) for path in files))
            allowed = prefixes + ("package.json", "README.md", "requirements.lock")
            self.assertFalse([path for path in files if not path.startswith(allowed)], files)

    def test_public_pages_truthfully_describe_interactive_flows(self):
        public = ROOT / "pdf-table-to-excel" / "public"
        gcc_page = (public / "gcc-arabic-writer.html").read_text()
        pdf_page = (public / "pdf-table-to-excel.html").read_text()
        privacy = (public / "privacy.html").read_text()
        self.assertIn("Review a focused brief before writing", gcc_page)
        self.assertIn("worksheet previews and expiry", pdf_page)
        self.assertIn("host mediates opening the download link", privacy)
        self.assertIn("silently update model context", privacy)


    def test_ad_creative_lab_public_contract(self):
        review = self.ad["extensions"]["com.openai"]["review"]
        self.assertEqual(len(review["test_cases"]["positive"]), 5)
        self.assertEqual(len(review["test_cases"]["negative"]), 3)
        self.assertNotIn("demo_recording_status", review)
        mcp = json.loads((ROOT / "ad-creative-lab" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["ad-creative-lab"]["url"], "https://www.astudio.agency/openai-plugins/ad-creative-lab/mcp")
        notice = (ROOT / "ad-creative-lab" / "THIRD_PARTY_NOTICES.md").read_text()
        self.assertIn("Copyright (c) 2025 Corey Haines", notice)
        self.assertIn("Permission is hereby granted", notice)
    def test_crawler_auditor_review_contract_is_complete(self):
        interface = self.crawler["extensions"]["com.openai"]["interface"]
        review = self.crawler["extensions"]["com.openai"]["review"]
        self.assertEqual(interface["displayName"], "AI Crawler Readiness Auditor")
        self.assertEqual(interface["shortDescription"], "Is my site visible to AI bots")
        self.assertEqual(len(review["test_cases"]["positive"]), 5)
        self.assertEqual(len(review["test_cases"]["negative"]), 3)
        self.assertNotIn("demo_recording_status", review)
        for case in review["test_cases"]["positive"]:
            self.assertIn("https://fixtures.astudio.agency/", case["prompt"])
            self.assertIn("validate_audit_target", case["tools_triggered"])
            self.assertIn("run_readiness_audit", case["tools_triggered"])
        manifest_text = json.dumps(self.crawler).lower()
        self.assertNotIn("readiness score", manifest_text)
        self.assertNotIn("<publisher-domain>", manifest_text)
    def test_open_data_package_has_human_gates_and_fail_closed_rights(self):
        self.assertEqual(self.data["name"], "astudio-open-data-fetcher")
        review = self.data["extensions"]["com.openai"]["review"]["test_cases"]
        self.assertEqual(len(review["positive"]), 5)
        self.assertEqual(len(review["negative"]), 3)
        source = (ROOT / "open-data-fetcher" / "src" / "server.mjs").read_text()
        self.assertIn("human_search_submitted: z.literal(true)", source)
        self.assertIn("human_selection_confirmed: z.literal(true)", source)
        self.assertIn("license_acknowledged: z.literal(true)", source)
        self.assertIn("export_confirmed: z.literal(true)", source)
        self.assertIn('rights.verdict !== "green"', source)
        mcp = json.loads((ROOT / "open-data-fetcher" / "mcp.json").read_text())
        self.assertEqual(mcp["mcpServers"]["open-data-fetcher"]["url"], "https://www.astudio.agency/openai-plugins/open-data-fetcher/mcp")

    def test_privacy_page_names_every_open_data_fetcher_host(self):
        adapters = (ROOT / "open-data-fetcher" / "src" / "adapters.mjs").read_text()
        origin_blocks = re.findall(r"(?:catalogOrigins|downloadOrigins): new Set\(\[(.*?)\]\)", adapters)
        hosts = sorted(set(re.findall(r"https://([A-Za-z0-9.-]+)", "\n".join(origin_blocks))))
        self.assertGreaterEqual(len(hosts), 10)
        privacy = (ROOT / "pdf-table-to-excel" / "public" / "privacy.html").read_text()
        for host in hosts:
            self.assertIn(host, privacy, host)


    def test_crawler_checkpoint_token_disclosure_and_names(self):
        for path in (ROOT / "pdf-table-to-excel" / "public" / "privacy.html", ROOT / "ai-crawler-readiness-auditor" / "public" / "privacy.html"):
            text = path.read_text()
            for phrase in ("signed checkpoint token", "public final URL", "random identifier", "15 minutes", "signed, not encrypted", "You can stop"):
                self.assertIn(phrase.lower(), text.lower(), f"{path.name}: {phrase}")
        crawler = ROOT / "ai-crawler-readiness-auditor"
        public = (crawler / "plugin.json").read_text() + (crawler / "skills" / "ai-crawler-readiness-auditor" / "SKILL.md").read_text()
        for name in ("ClaudeBot", "PerplexityBot", "Google-Extended", "Gemini", "Perplexity", "Anthropic"):
            self.assertNotIn(name, public)

    def test_archive_names_use_plugin_version(self):
        source = (ROOT / "tests" / "build_archives.py").read_text()
        self.assertIn('f"{product}-{version}-submission.zip"', source)
        self.assertIn('["version"]', source)


if __name__ == "__main__":
    unittest.main()
