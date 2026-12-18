---
title: 【GitHub】Adding custom CodeQL queries to Code Scanning
source: https://blog.github.com/security/adding-custom-codeql-queries-to-code-scanning/
source_host: blog.github.com
clip_date: 2026-12-19T02:21:05+08:00
trace_id: ae9f2e8a-de8b-487f-b586-ab47ff38c495
content_hash: e7c4cf065d1ff04c83a8fe1e3f612ada2ce9abb75945bbca0534297c796be4b9
status: synced
tags:
  - GitHub
series: null
feed_source: GitHub Blog·Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43a75244-d011-818d-8947-daad4a1e5f15
ioc: null
---

CodeQL is a static code analysis tool that finds vulnerabilities in code and is built into GitHub’s [Code Scanning](https://docs.github.com/en/code-security/concepts/code-scanning/code-scanning). In most cases, the default setting is sufficient, but for others, for example, when you would like to catch bug classes specific to your codebase, it could be beneficial to set up custom CodeQL queries.

CodeQL finds vulnerabilities by taking the source code of a project, parsing that code into a database of facts about your source code—a CodeQL database—and then running specialized CodeQL queries which spot vulnerable patterns in the code. Maintainers of open source repositories on GitHub can enable [Code Scanning with CodeQL](https://docs.github.com/code-security/concepts/code-scanning/codeql/codeql-code-scanning) for free to detect vulnerabilities in their projects.

Code Scanning launches a GitHub Actions workflow which runs CodeQL analyses for various vulnerability types and then uploads their results to the Code Scanning tab of your repository.

You can configure Code Scanning with CodeQL in one of the three ways:

-   [Default setup](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/configure-code-scanning/configure-code-scanning), which automatically chooses the languages to analyze, query suite to run, and events that trigger scans.
-   [Advanced setup](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/configure-code-scanning/configuring-advanced-setup-for-code-scanning#configuring-advanced-setup-for-code-scanning-with-codeql), which adds the CodeQL workflow to your repository. Since CodeQL is run using an actions workflow, it can be customized like any actions workflow to best suit your project’s needs—on every push, pull request, on schedule, etc.
-   [In an external CI system](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/integrate-with-existing-tools/use-with-existing-ci-system), which runs the CodeQL CLI directly and uploads the results to GitHub.

Using the default setup is straightforward and can be enabled in several clicks. But, if you want to get even more out of Code Scanning with CodeQL, you may want to configure its options in the advanced setup and add custom CodeQL queries. In this blog, we'll walk through how to do this.

## Advanced Code Scanning setup

We will use code scanning configurations from [Exiv2/exiv2](https://github.com/Exiv2/exiv2) and [pypi/warehouse](https://github.com/pypi/warehouse) as examples to make it easier to visualize the options that exist.

When enabling code scanning with CodeQL on GitHub, you will be presented with two options: the [default setup](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/configure-code-scanning/configure-code-scanning) and the [advanced setup](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/configure-code-scanning/configuring-advanced-setup-for-code-scanning). If you choose the advanced setup, an automatically generated actions workflow file tailored to scan code in your repository will be created for you. Alternatively, you can add an actions workflow yourself. From a high-level point of view, the actions workflow will:

1.  Check out the code with `actions/checkout`. You can add steps to download submodules and dependencies here.
2.  Initialize CodeQL with `github/codeql-action/init` to start CodeQL analysis. You can add CodeQL configuration options here either directly in the workflow, or in a separate yaml file (see "CodeQL configuration" section).
3.  Optionally build your code with `github/codeql-action/autobuild`. Alternatively, you can supply manual build steps (see the "Language and build mode selection" and "Additional build steps (optional)" sections).
4.  Perform CodeQL analysis with `github/codeql-action/analyze`.

For a reminder on how actions workflows work and can be configured, see [this Actions cheat sheet](https://github.github.io/actions-cheat-sheet/actions-cheat-sheet.html).

### Workflow configuration options

You can customize the actions workflow for Code Scanning. Some of the most relevant actions configuration options for Code Scanning are listed below, and selected bullet points have their own sections:

-   Trigger options - `push`, `pull_request`, `schedule`, and more. See the docs for more options.
-   Languages to scan and build modes to use, which will be filled out automatically based on the languages used in your repository.
-   Install additional dependencies and submodules, so they are included in the analyzed code. For example, `warehouse` has [setup steps](https://github.com/pypi/warehouse/blob/6571ef3b05031a00ec10140abdfac2b8b9e4ad66/.github/workflows/codeql-analysis.yml#L39-L53) for installing Python and dependencies.
-   Filter out files and paths to ignore with `paths-ignore`, so alerts are not created for these files. If you are using `manual` build mode for a language, follow the guidelines in “Filtering out results from irrelevant folders” section.
-   And naturally, the CodeQL configuration! Which we will do in a separate configuration file `codeql-config.yml` and outline the options in the “CodeQL configuration” section below.

See the CodeQL analysis actions workflow for [exiv2](https://github.com/Exiv2/exiv2/blob/95e9f03b7ffb95083900a0e19c9bfbb64d4ca29e/.github/workflows/codeql-analysis.yml) and for [warehouse](https://github.com/pypi/warehouse/blob/6571ef3b05031a00ec10140abdfac2b8b9e4ad66/.github/workflows/codeql-analysis.yml) to use as an example.

### Language and build mode selection

The generated Actions workflow will contain a section with the languages to be analyzed and the build modes used in a matrix. By default, the workflow will specify a language matrix with all the CodeQL-supported languages in the repository at the time of creating the workflow. For example, to have CodeQL scan actions workflows as well as C/C++ and Python code in a repository:

```yaml
    strategy:
      fail-fast: false
      matrix:
        include:
        - language: actions
          build-mode: none
        - language: cpp
          build-mode: manual
        - language: python
          build-mode: none
```

In majority of the cases, you can leave the `language` and `build-mode` options in the matrix in the generated Actions workflow as-is. However, for some codebases in compiled languages, you might need to use the `autobuild` mode, in which CodeQL will try to infer what the build steps should be, or the `manual` mode, in which we explicitly list what the build steps should be in a step later in the workflow. See [more information on build modes for compiled languages](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/manage-your-configuration/codeql-code-scanning-for-compiled-languages).

## CodeQL configuration

In the step using the `github/codeql-action/init` action, we can configure additional CodeQL query suites or custom queries to run.

### Query selection

There are [three query suites for each language provided by GitHub](https://docs.github.com/code-security/concepts/code-scanning/codeql/codeql-query-suites):

-   The default query suite, which is included in the Default Code Scanning setup and contains selected queries with lowest false positive rates.
-   `security-extended`, which contains the queries from the default suite and additional queries related to security which may have higher false positive rates.
-   `security-and-quality`, which contains the queries in `security-extended` and additional queries that spot issues related to code quality.

You can see which queries are included in which query suite for each language in the documentation, for example [here for Python query suites](https://docs.github.com/code-security/reference/code-scanning/codeql/codeql-queries/python-built-in-queries).

You can also use other query suites or query packs or create your own (more on that in the "Creating and sharing custom CodeQL queries" section). Here are a few popular examples:

-   [GitHub Security Lab CodeQL Community Packs](https://github.com/GitHubSecurityLab/CodeQL-Community-Packs)
-   [Trail of Bits CodeQL queries](https://github.com/trailofbits/codeql-queries)

If you’d like to use the default suite, no changes are required here. To use e.g. `security-extended`, use `queries: security-extended` under `with:`. For [external query packs](https://docs.github.com/en/code-security/reference/code-scanning/workflow-configuration-options#using-query-packs), use `packs: scope/pack`. For example:

```yaml
- uses: github/codeql-action/init@v4
  with:
    languages: ${{ matrix.language }}
    build-mode: ${{ matrix.build-mode }}
    packs: githubsecuritylab/codeql-${{ matrix.language }}-queries
```

### Separate CodeQL configuration file

We can also set query configuration in a separate config file. For example, in a separate `codeql-config.yml` file in the `.github/codeql` folder (note the file can be named anything and placed anywhere, the naming scheme here is just a convention). Having a separate file for query configuration makes it more portable. It’s also possible to configure one `codeql-config.yml` to be used [across multiple repositories in an organization](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/manage-your-configuration/edit-default-setup#customizing-default-setup-with-a-configuration-file).

```yaml
    - name: Initialize CodeQL
      uses: github/codeql-action/init@v4
      with:
        languages: ${{ matrix.language }}
        build-mode: ${{ matrix.build-mode }}
        config-file: .github/codeql/codeql-config.yml
```

In our example, the `codeql-config.yml` file is configured to run a query suite `security-extended` as well as any queries that are in the `.github/codeql-queries/cpp-queries` folder. The query filter also excludes several queries, that are not relevant.

`.github/codeql/codeql-config.yml`

```yaml
query-filters:
  - exclude:
      id:
        - cpp/openssl-heartbleed
        - cpp/cgi-xss
```

### Additional build steps (optional)

In most cases, you can use `build-mode: none` for your advanced code scanning setup, but there are exceptions if your codebase uses build steps, which can generate files that should be included in CodeQL analysis. For most compiled languages, using [build mode `none`](https://docs.github.com/en/code-security/how-tos/find-and-fix-code-vulnerabilities/manage-your-configuration/codeql-for-compiled-languages#use-none-build-mode-for-codeql) or `autobuild` is enough, but if you are getting CodeQL build errors, you might need to add build steps for the codebase. For example, you might want to specify the build process to use.

```yaml
    - name: Build (manual)
      if: matrix.build-mode == 'manual'
      shell: bash
      run: |
        spin build
```

Remember that if your codebase requires submodules or dependencies to build, you can either add the steps to run them here or after the `actions/checkout` step.

### Filtering out results from irrelevant folders

When the CodeQL analysis finishes, it produces the alert results in the [SARIF format](https://docs.github.com/code-security/concepts/code-scanning/sarif-files).

For interpreted languages and compiled languages without custom build steps, we can [filter out irrelevant folders from the analysis by adding `paths-ignore`](https://docs.github.com/code-security/reference/code-scanning/workflow-configuration-options#specifying-directories-to-scan) to the custom configuration file. For example, [warehouse excludes several folders](https://github.com/pypi/warehouse/blob/main/.github/codeql/codeql-config.yml#L1-L13).

However, if we are using `build-mode: manual`, instead of using `paths-ignore`, we can filter out irrelevant folders from results after the analysis by using a separate `filter-sarif` action. Using `filter-sarif` removes the results that are in the irrelevant folders from the SARIF. For example:

```yaml
    - name: Perform CodeQL Analysis
      uses: github/codeql-action/analyze@v4
      with:
        category: "/language:${{matrix.language}}"
        output: sarif-results
        upload: failure-only

    - name: Filter SARIF results
      if: matrix.language == 'cpp'
      uses: advanced-security/filter-sarif@v1
      with:
        patterns: |
          -dist/**
          -build/**
          -test/**
        input: sarif-results/cpp.sarif
        output: sarif-results/cpp.sarif

    - name: Upload SARIF
      uses: github/codeql-action/upload-sarif@v4
      with:
        sarif_file: sarif-results
```

Here we filter out results from `dist`, `build`, and `test` folders.

## Creating and adding custom CodeQL queries to Code Scanning

If you want to catch bugs or vulnerabilities specific to your codebase, you could create a CodeQL query for them and add it to your Code Scanning configuration so they are run each time you run CodeQL.

Alternatively, if your project is a library that is used by others, it may have its own sources, sinks, or ways to use it insecurely, for example, by not using the secure default. In that case, you might want to create CodeQL models for sources, sinks or write queries, which projects that use your library could add to their Code Scanning configuration.

The easiest way to create and test a CodeQL query or a model is by using the [VS Code CodeQL Starter Workspace](https://github.com/github/vscode-codeql-starter).

### Create custom CodeQL queries and models with Copilot

Knowing what queries your codebase could have requires deep knowledge of the codebase, security vulnerabilities that might affect it, as well as knowing how to write CodeQL. Depending on if your project is a standalone app or a library, you might want to write queries to find bugs common in your codebase or CodeQL models, in case your project could be used in an insecure way (e.g., if it allows a less secure default, you may want your users to be able to catch that with CodeQL).

You can prompt Copilot to suggest CodeQL queries and models that could be used in your code scanning setup. The maintainer of [openapistack/openapi-backend](https://github.com/openapistack/openapi-backend), [anttiviljami](https://github.com/anttiviljami), prompted Copilot with a threat model of the codebase and a prompt:

```
Research are there insecure setups / uses / configurations of this library, that we could distribute a codeql query for
```

Copilot then created QL packs with queries and models, which detect insecure ways the library could be used and users of `openapi-backend` can add these packs and models in their advanced code scanning setup. The packs are available in [openapistack/openapi-backend-codeql](https://github.com/openapistack/openapi-backend-codeql).

### Create a QL pack in the VS Code CodeQL Starter workspace

For running CodeQL queries, we need [CodeQL packs](https://docs.github.com/code-security/tutorials/customize-code-scanning/creating-and-working-with-codeql-packs), which are directories with a `qlpack.yml` file that contains information about the dependencies needed for running the queries in that directory and are used to package and version queries.

The VS Code CodeQL Starter Workspace contains CodeQL packs for each language, which you can use for writing and testing queries, but if you want to create and share queries, you will want to create your own CodeQL pack. You can create one by using the CodeQL CLI by [using the `gh` CLI extension](https://github.com/github/gh-codeql/), [installing it yourself](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/scan-from-the-command-line/setting-up-the-codeql-cli), or using the CodeQL CLI that comes with the VS Code CodeQL extension.

In short, you’d need to first create a pack:

```bash
codeql pack init my-repo/repo-codeql-queries-cpp
```

Then add and install its dependencies:

```bash
codeql pack add codeql/cpp-all
codeql pack install
```

This will create a QL pack with contents:

```yaml
---
library: false
warnOnImplicitThis: false
name: my-repo/repo-codeql-queries-cpp
version: 1.0.0
dependencies:
  codeql/cpp-all: ^8.0.1
```

For details, follow [this guide to create and share CodeQL queries with CodeQL packs](https://github.blog/security/vulnerability-research/sharing-security-expertise-through-codeql-packs-part-i/).

### Write a CodeQL query and upload it to your repository

[CodeQL zero to hero part 2: Getting started with CodeQL](https://blog.github.com/developer-skills/github/codeql-zero-to-hero-part-2-getting-started-with-codeql/) introduces how to write CodeQL queries in more depth. In short: get a CodeQL database of your codebase, write queries in the folder with a CodeQL pack in the VS Code CodeQL Starter Workspace and run them against the codebase, then either upload the pack and queries to the repository with an advanced code scanning setup or publish the pack and reference it in the CodeQL configuration.

In the "Separate CodeQL configuration file" section we described a CodeQL configuration, which we paste here again for easier reference:

`.github/codeql/codeql-config.yml`

```yaml
name: "Advanced CodeQL config"

queries:
    - uses: security-extended
    - uses: ./.github/codeql-queries/cpp-queries
query-filters:
  - exclude:
      id:
        - cpp/openssl-heartbleed
        - cpp/cgi-xss
```

The configuration uses queries stored in the repository in the `./.github/codeql-queries/cpp-queries`. For example, `exiv2` uses queries stored in [`exiv2-cpp-queries` folder](https://github.com/Exiv2/exiv2/tree/95e9f03b7ffb95083900a0e19c9bfbb64d4ca29e/.github/codeql-queries/exiv2-cpp-queries).

### Publish queries as a QL pack for others to use

Note that if you plan to use the queries you’ve written in only one repository, you don’t need to publish the CodeQL pack. The queries can live in the repository and be referenced by the CodeQL actions workflow directly, which is what we described in the "Separate CodeQL configuration file" section. See [more information on publishing QL packs](https://docs.github.com/code-security/how-tos/find-and-fix-code-vulnerabilities/scan-from-the-command-line/publish-and-use-packs).

## Next steps

When you have your advanced code scanning configuration ready, you can [enable it in your organization at scale](https://docs.github.com/code-security/how-tos/secure-at-scale/configure-organization-security/configure-specific-tools/configuring-advanced-setup-for-code-scanning-with-codeql-at-scale). If you use the default setup, you can also [enable it at scale](https://docs.github.com/code-security/how-tos/secure-at-scale/configure-organization-security/configure-specific-tools/code-scanning-at-scale).

For another look on CodeQL and Code Scanning, also check out [this great CodeQL guide](https://appsec.guide/docs/static-analysis/codeql/) by Trail of Bits.

The post [Adding custom CodeQL queries to Code Scanning](https://blog.github.com/security/adding-custom-codeql-queries-to-code-scanning/) appeared first on [The GitHub Blog](https://blog.github.com/).
