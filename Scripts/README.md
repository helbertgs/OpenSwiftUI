# Scripts

## apidiff.py — medição da API pública (ADR 0002, Apêndice C)

Compara a API pública do OpenSwiftUI com a do SwiftUI da Apple.

### Como funciona

1. Lê `SwiftUI.swiftinterface` e `SwiftUICore.swiftinterface` do SDK do Xcode
   (`<SDK>/System/Library/Frameworks/<Módulo>.framework/Modules/<Módulo>.swiftmodule/*.swiftinterface`).
2. Percorre `Sources/OpenSwiftUI/**/*.swift`.
3. Extrai tipos (`struct`, `class`, `enum`, `protocol`, `actor`, `typealias`) e membros públicos
   (nome e rótulos dos argumentos) e as conformâncias, somando as `extension`s ao tipo estendido.
4. Grava seis JSON em `--out`: `swiftui_types`, `osu_types`, `swiftui_members`, `osu_members`,
   `swiftui_conforms`, `osu_conforms`.
5. Com `--diff`, grava também `type_diff.json` (ausentes, extras, em comum) e
   `missing_buckets.json` (ausentes agrupados em áreas por padrão de nome; é heurística).

### Como rodar

Requisitos: Python 3 (só biblioteca padrão); macOS com Xcode para ler o SDK.

```bash
python3 Scripts/apidiff.py --sdk "$(xcrun --show-sdk-path)" --sources Sources/OpenSwiftUI --out .build/apidiff --diff
```

- `--sdk` (padrão: `xcrun --show-sdk-path`), `--sources` (padrão: `Sources/OpenSwiftUI`), `--out` (padrão: `.build/apidiff`).
- Imprime a versão do SDK usado.
- `--markdown [ARQUIVO]` (padrão: `.build/apidiff/API_DIFF.md`) gera um relatório em Markdown: um resumo e uma seção por área (`Layout`, `Control and Styles`, …), cada uma com a tabela de tipos (está no OSU? está no SwiftUI?) e, para os tipos presentes nos dois, uma tabela recolhível de membros, com os que faltam no OSU primeiro. `--member-limit N` limita as linhas de membros por tipo (0 = todas).
- **A leitura do SDK é opcional:** sem Xcode, imprime "Skipped" e sai com código 0.

### Limites

Não compara tipos de parâmetro, de retorno nem genéricos; sobrecargas com os mesmos rótulos
colapsam; conformâncias sintetizadas de `enum` podem aparecer como ausentes. O agrupamento em áreas
é heurístico (por exemplo, tipos de *keyframe* caem em "animacao"). O modo `--check` com linha de base
versionada (`Scripts/api-baseline.json`) ainda não foi implementado.

## Spike de Observation

Teste: `Tests/OpenSwiftUITests/ObservationSpikeTests.swift`, atrás de `#if canImport(Observation)`.

**Resultado (2026-12-11, macOS arm64, Swift 6.4 `swiftlang-6.4.0.34.1`):** o módulo `Observation` existe e
`@Observable` + `withObservationTracking` funcionam (dispara uma vez ao mudar uma propriedade lida; ignora
propriedades não lidas). **Windows e Linux ainda não foram testados** — rodar `swift test --filter ObservationSpike`
em um toolchain Windows para fechar Q-13. Sem o módulo `Observation`, o recuo é `ObservableObject`/`ObservedObject`
do OpenCombine (R-19) e o teste simplesmente não compila (fica fora pelo `#if`).
