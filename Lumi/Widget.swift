import AppIntents
import SwiftUI
import WidgetKit

struct Entrada: TimelineEntry {
    let date: Date
    let modelo: Modelo
}
struct Provedor: TimelineProvider {
    func item(_ context: Context) -> Entrada {
        let size = context.family == .systemLarge ? 2 : (context.family == .systemMedium ? 1 : 0)
        var modelo = Compartilhado.ler(size) ?? Modelo.tema([0,1,4][size])
        modelo.size = size
        return Entrada(date:Date(),modelo:modelo)
    }
    func placeholder(in context: Context) -> Entrada { Entrada(date:Date(),modelo:Modelo()) }
    func getSnapshot(in context: Context, completion: @escaping (Entrada) -> Void) { completion(item(context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entrada>) -> Void) {
        let first = item(context)
        let start = Calendar.current.dateInterval(of:.minute,for:first.date)?.start ?? first.date
        let entries = (0..<120).map { Entrada(date:start.addingTimeInterval(Double($0)*60),modelo:first.modelo) }
        completion(Timeline(entries:entries,policy:.after(start.addingTimeInterval(5400))))
    }
}
struct LumiWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind:"LumiPrincipal",provider:Provedor()) { entry in
            Conteudo(modelo:entry.modelo,data:entry.date)
                .containerBackground(for:.widget) { Fundo(modelo:entry.modelo) }
        }
        .configurationDisplayName("Lumi")
        .description("Uma criação diferente para cada tamanho.")
        .supportedFamilies([.systemSmall,.systemMedium,.systemLarge])
        .contentMarginsDisabled()
    }
}

struct ProvedorColecao: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entrada { Entrada(date:Date(),modelo:Modelo.tema(1)) }
    func modelo(_ configuracao: ConfigurarWidgetLumi, _ context: Context) -> Modelo {
        let size = context.family == .systemLarge ? 2 : (context.family == .systemMedium ? 1 : 0)
        let id = configuracao.escolha?.id ?? "preset-1-1"
        var item = BibliotecaLumi.modelo(id,em:Compartilhado.pasta) ?? BibliotecaLumi.preset(id) ?? Modelo.tema(1)
        item.size = size
        return item
    }
    func snapshot(for configuration: ConfigurarWidgetLumi, in context: Context) async -> Entrada {
        Entrada(date:Date(),modelo:modelo(configuration,context))
    }
    func timeline(for configuration: ConfigurarWidgetLumi, in context: Context) async -> Timeline<Entrada> {
        let item = modelo(configuration,context)
        let agora = Date()
        let start = Calendar.current.dateInterval(of:.minute,for:agora)?.start ?? agora
        let entradas = (0..<120).map { Entrada(date:start.addingTimeInterval(Double($0)*60),modelo:item) }
        return Timeline(entries:entradas,policy:.after(start.addingTimeInterval(5400)))
    }
}
struct WidgetColecaoLumi: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind:"LumiColecao",intent:ConfigurarWidgetLumi.self,provider:ProvedorColecao()) { entrada in
            ColecaoView(entrada:entrada)
                .containerBackground(for:.widget) { FundoColecao(modelo:entrada.modelo) }
        }
        .configurationDisplayName("Lumi · Escolher widget")
        .description("Escolha um relógio, calendário, arte ou uma criação salva. Cada widget pode ser diferente.")
        .supportedFamilies([.systemSmall,.systemMedium,.systemLarge,.accessoryCircular,.accessoryRectangular,.accessoryInline])
        .contentMarginsDisabled()
    }
}
struct FundoColecao: View {
    @Environment(\.widgetFamily) private var family
    let modelo: Modelo
    var body: some View {
        switch family {
        case .accessoryCircular,.accessoryRectangular,.accessoryInline: Color.clear
        default: Fundo(modelo:modelo)
        }
    }
}
struct ColecaoView: View {
    @Environment(\.widgetFamily) private var family
    let entrada: Entrada
    var simbolo: String {
        let bg = entrada.modelo.bg
        return (0...4).contains(bg) ? ["leaf.fill","moon.stars.fill","heart.fill","sun.max.fill","drop.fill"][bg] : "sparkles"
    }
    var body: some View {
        switch family {
        case .accessoryInline:
            Label { Text(entrada.date,style:.time) } icon: { Image(systemName:simbolo) }
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing:1) {
                    Image(systemName:simbolo).font(.system(size:13,weight:.semibold))
                    Text(entrada.date,format:.dateTime.hour(.twoDigits(amPM:.omitted)).minute())
                        .font(.system(size:14,weight:.semibold,design:.rounded)).minimumScaleFactor(0.65).lineLimit(1)
                }.padding(5)
            }
        case .accessoryRectangular:
            HStack(spacing:7) {
                Image(systemName:simbolo).font(.title2).widgetAccentable()
                VStack(alignment:.leading,spacing:1) {
                    Text(entrada.date,format:.dateTime.hour(.twoDigits(amPM:.omitted)).minute()).font(.headline).lineLimit(1)
                    Text(entrada.date,format:.dateTime.weekday(.abbreviated).day().month(.abbreviated)).font(.caption2).lineLimit(1)
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading).padding(4)
        default: Conteudo(modelo:entrada.modelo,data:entrada.date)
        }
    }
}

@available(iOS 18.0, *)
struct ControleDoLumi: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(kind: "br.lumi.abrirTema", intent: EscolherTema.self) { escolha in
            ControlWidgetButton(action: AbrirTema(tema: escolha.tema)) {
                Label(Modelo.nomes[escolha.tema.indice], systemImage: escolha.tema.simbolo)
            }
        }
        .displayName("Abrir tema do Lumi")
        .description("Escolha o tema que quer abrir no editor.")
    }
}

@main
struct ColecaoLumi: WidgetBundle {
    var body: some Widget {
        LumiWidget()
        WidgetColecaoLumi()
        WidgetPainelLumi()
        if #available(iOS 18.0, *) {
            ControleDoLumi()
        }
    }
}
