import AppIntents
import SwiftUI
import UIKit
import WidgetKit

// The portrait panel has its own model, storage and widget configuration.
// None of the existing small/medium/large clock creation records are changed.
struct AtalhoPainel: Codable, Equatable {
    var app: String
    var titulo: String = ""
    var site: String = ""
    var cor: String? = nil
    var forma: String? = nil
    var nome: String { app == "site" ? (titulo.isEmpty ? "Site" : titulo) : (DadosAtalho.todos.first { $0.id == app }?.nome ?? "Vazio") }
    var simbolo: String { app == "site" ? "globe" : (DadosAtalho.todos.first { $0.id == app }?.simbolo ?? "plus") }
    var letra: String? { DadosAtalho.todos.first { $0.id == app }?.letra }
    var vazia: Bool { app == "vazio" }
    var url: URL? {
        if app == "site", let u = URL(string:site), ["https","http"].contains(u.scheme?.lowercased() ?? ""), u.host != nil { return u }
        return DadosAtalho.todos.first { $0.id == app }.flatMap { URL(string:$0.destino) }
    }
    var fallback: URL? { DadosAtalho.todos.first { $0.id == app }.flatMap { URL(string:$0.web) } }
    var valido: Bool {
        (app == "vazio" || (app == "site" && url != nil) || DadosAtalho.todos.contains { $0.id == app }) &&
        titulo.count <= 28 && site.count <= 1500 &&
        (cor == nil || (cor!.count == 7 && cor!.first == "#" && UInt32(cor!.dropFirst(),radix:16) != nil)) &&
        (forma == nil || ["tema","pill","square"].contains(forma!))
    }
}
struct DadosAtalho: Identifiable {
    let id: String
    let nome: String
    let simbolo: String
    let letra: String?
    let destino: String
    let web: String
    static let todos: [DadosAtalho] = [
        .init(id:"instagram",nome:"Instagram",simbolo:"camera",letra:nil,destino:"instagram://app",web:"https://www.instagram.com/"),
        .init(id:"tiktok",nome:"TikTok",simbolo:"music.note",letra:nil,destino:"https://www.tiktok.com/",web:"https://www.tiktok.com/"),
        .init(id:"youtube",nome:"YouTube",simbolo:"play.rectangle.fill",letra:nil,destino:"youtube://",web:"https://www.youtube.com/"),
        .init(id:"spotify",nome:"Spotify",simbolo:"waveform",letra:nil,destino:"spotify:",web:"https://open.spotify.com/"),
        .init(id:"x",nome:"X",simbolo:"xmark",letra:"X",destino:"twitter://",web:"https://x.com/"),
        .init(id:"netflix",nome:"Netflix",simbolo:"film",letra:"N",destino:"https://www.netflix.com/",web:"https://www.netflix.com/"),
        .init(id:"whatsapp",nome:"WhatsApp",simbolo:"phone.bubble.fill",letra:nil,destino:"whatsapp://",web:"https://www.whatsapp.com/"),
        .init(id:"facebook",nome:"Facebook",simbolo:"person.2.fill",letra:"f",destino:"fb://",web:"https://www.facebook.com/"),
        .init(id:"safari",nome:"Navegador",simbolo:"safari",letra:nil,destino:"https://www.google.com/",web:"https://www.google.com/"),
        .init(id:"chrome",nome:"Chrome",simbolo:"globe",letra:nil,destino:"googlechrome://www.google.com/",web:"https://www.google.com/"),
        .init(id:"music",nome:"Apple Music",simbolo:"music.note",letra:nil,destino:"music://",web:"https://music.apple.com/"),
        .init(id:"maps",nome:"Mapas",simbolo:"map.fill",letra:nil,destino:"https://maps.apple.com/",web:"https://maps.apple.com/"),
        .init(id:"mail",nome:"E-mail",simbolo:"envelope.fill",letra:nil,destino:"mailto:",web:""),
        .init(id:"appstore",nome:"App Store",simbolo:"a.circle",letra:nil,destino:"https://apps.apple.com/",web:"https://apps.apple.com/")
    ]
}
struct AdesivoPainel: Codable, Identifiable, Equatable {
    var id = UUID()
    var simbolo = "✦"
    var foto: Data?
    var x = 0.78
    var y = 0.28
    var escala = 0.13
    var giro = 0.0
    var valido: Bool {
        simbolo.count <= 12 && (0.04...0.96).contains(x) && (0.04...0.96).contains(y) &&
        (0.06...0.32).contains(escala) && (-180...180).contains(giro) && (foto?.count ?? 0) <= 240_000
    }
}
struct ModeloPainel: Codable, Equatable {
    var nome = "Rosa negra"
    var tema = 1
    var variante = 0
    var fundo = "tema"
    var corFundo = "#260A18"
    var opacidade = 86
    var fonte = 1
    var corTexto = "#FFE9EC"
    var vidro = 65
    var mostrarPassos = true
    var mostrarBrilho = true
    var mostrarRede = true
    var meta = 5000
    var moduloArte = "arte"
    var moduloBase = "musica"
    var musica = "spotify"
    var frase = ""
    var atalhos = ["instagram","spotify","youtube","tiktok","x","whatsapp"].map { AtalhoPainel(app:$0) }
    var fotoArte: Data?
    var fotoFundo: Data?
    var adesivos: [AdesivoPainel] = []

    static func preset(_ t: Int) -> ModeloPainel {
        let i = Modelo.nomes.indices.contains(t) ? t : 1
        let m = Modelo.tema(i)
        var painel = ModeloPainel()
        painel.tema = i
        painel.nome = "\(m.name) · Painel"
        painel.corFundo = m.shade
        painel.corTexto = m.ink
        painel.fonte = m.font
        return painel
    }
    var valido: Bool {
        Modelo.nomes.indices.contains(tema) && (0...2).contains(variante) &&
        (0...100).contains(opacidade) && (0...100).contains(vidro) && (0...3).contains(fonte) &&
        (500...50000).contains(meta) && nome.count <= 64 && !nome.isEmpty && frase.count <= 80 &&
        ["tema","cor","degrade","foto","sem"].contains(fundo) &&
        ["arte","relogio","calendario","sem"].contains(moduloArte) &&
        ["musica","relogio","calendario","frase","sem"].contains(moduloBase) &&
        ["spotify","music","youtube"].contains(musica) &&
        atalhos.count == 6 && atalhos.allSatisfy(\.valido) &&
        adesivos.count <= 8 && adesivos.allSatisfy(\.valido) &&
        (fotoArte?.count ?? 0) <= 550_000 && (fotoFundo?.count ?? 0) <= 550_000 &&
        [corTexto,corFundo].allSatisfy { $0.count == 7 && $0.first == "#" && UInt32($0.dropFirst(),radix:16) != nil }
    }
    var paleta: [String] {
        let cores = [
            [["#CDB28F","#F2E2C9","#FFF3D9"],["#D7C6AE","#F4EBDA","#FFF9EB"],["#BEA989","#DBCFB6","#E4DBBD"]],
            [["#8D203D","#180611","#FFB1BF"],["#542044","#170D25","#FFAADC"],["#AC242A","#200609","#FFCCA7"]],
            [["#A86ACD","#491B72","#F9BFFD"],["#DB5FB3","#662C77","#FFF0F9"],["#6579DB","#241657","#C4DEFF"]],
            [["#C36A13","#193D31","#FFDC89"],["#A24726","#512B20","#FFB67A"],["#B48A32","#353F26","#F5E1AE"]],
            [["#438AE3","#1C4F9D","#B8F7FF"],["#67BCC8","#264C85","#E1FCFF"],["#8B79DE","#382C80","#E5D6FF"]]
        ]
        return cores[min(max(tema,0),4)][min(max(variante,0),2)]
    }
    var corPrincipal: Color { Color(hex:paleta[0]) }
    var corProfunda: Color { Color(hex:paleta[1]) }
    var brilho: Color { Color(hex:paleta[2]) }
    var design: Font.Design { [.default,.serif,.monospaced,.rounded][min(max(fonte,0),3)] }
}
struct RegistroPainel: Codable, Identifiable {
    let id: String
    let nome: String
    let tema: Int
}
struct DadosPainel: Codable, Equatable {
    var atualizado: Date?
    var bateria: Int?
    var brilho: Int?
    var passos: Int?
    var dataPassos: Date?
    var rede: String?
    var modelo: String?
    var sistema: String?
    func passosHoje(_ data: Date) -> Int? {
        guard let dataPassos, Calendar.current.isDate(dataPassos,inSameDayAs:data) else { return nil }
        return passos
    }
}
enum BibliotecaPainel {
    static func lista(_ pasta: URL?) -> [RegistroPainel] {
        guard let pasta, let dados = try? Data(contentsOf:pasta.appendingPathComponent("paineis.json")),
              let lista = try? JSONDecoder().decode([RegistroPainel].self,from:dados) else { return [] }
        return lista.filter { UUID(uuidString:$0.id) != nil && Modelo.nomes.indices.contains($0.tema) }
    }
    static func modelo(_ id: String, em pasta: URL?) -> ModeloPainel? {
        if id.hasPrefix("painel-"), let t = Int(id.dropFirst(7)), Modelo.nomes.indices.contains(t) { return .preset(t) }
        guard UUID(uuidString:id) != nil, let pasta,
              let bytes = try? Data(contentsOf:pasta.appendingPathComponent("painel-\(id).json")), bytes.count < 5_000_000,
              let m = try? JSONDecoder().decode(ModeloPainel.self,from:bytes), m.valido else { return nil }
        return m
    }
    static func gravar(_ m: ModeloPainel, id: String, em pasta: URL) throws {
        try FileManager.default.createDirectory(at:pasta,withIntermediateDirectories:true)
        try JSONEncoder().encode(m).write(to:pasta.appendingPathComponent("painel-\(id).json"),options:.atomic)
        let nova = [RegistroPainel(id:id,nome:m.nome,tema:m.tema)] + lista(pasta).filter { $0.id != id }
        try JSONEncoder().encode(nova).write(to:pasta.appendingPathComponent("paineis.json"),options:.atomic)
    }
    static func salvar(_ m: ModeloPainel,id: String) throws -> Bool {
        guard m.valido, UUID(uuidString:id) != nil else { throw CocoaError(.fileWriteUnknown) }
        try gravar(m,id:id,em:BibliotecaLumi.local)
        guard let p = Compartilhado.pasta else { return false }
        do { try gravar(m,id:id,em:p); return true } catch { return false }
    }
    static func excluir(_ id: String) {
        guard UUID(uuidString:id) != nil else { return }
        for p in [BibliotecaLumi.local] + (Compartilhado.pasta.map { [$0] } ?? []) {
            try? JSONEncoder().encode(lista(p).filter { $0.id != id }).write(to:p.appendingPathComponent("paineis.json"),options:.atomic)
            try? FileManager.default.removeItem(at:p.appendingPathComponent("painel-\(id).json"))
        }
    }
    static func dados(_ pasta: URL?) -> DadosPainel {
        guard let pasta, let bytes = try? Data(contentsOf:pasta.appendingPathComponent("painel-dados.json")),
              let item = try? JSONDecoder().decode(DadosPainel.self,from:bytes) else { return DadosPainel() }
        return item
    }
    static func salvarDados(_ d: DadosPainel) {
        for p in [BibliotecaLumi.local] + (Compartilhado.pasta.map { [$0] } ?? []) {
            try? FileManager.default.createDirectory(at:p,withIntermediateDirectories:true)
            try? JSONEncoder().encode(d).write(to:p.appendingPathComponent("painel-dados.json"),options:.atomic)
        }
    }
    static func link(_ id: String, _ acao: String, _ slot: Int? = nil) -> URL {
        var c = URLComponents()
        c.scheme = "lumi-community-panel"; c.host = "action"
        c.queryItems = [URLQueryItem(name:"id",value:id),URLQueryItem(name:"acao",value:acao)]
        if let slot { c.queryItems?.append(URLQueryItem(name:"slot",value:String(slot))) }
        return c.url!
    }
}
struct EscolhaPainel: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Painel Lumi"
    static var defaultQuery = ConsultaPainel()
    let id: String
    let nome: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title:"\(nome)") }
}
struct ConsultaPainel: EntityQuery {
    func itens() -> [EscolhaPainel] {
        BibliotecaPainel.lista(Compartilhado.pasta).map { EscolhaPainel(id:$0.id,nome:$0.nome) } +
        Modelo.nomes.indices.map { EscolhaPainel(id:"painel-\($0)",nome:ModeloPainel.preset($0).nome) }
    }
    func suggestedEntities() async throws -> [EscolhaPainel] { itens() }
    func entities(for identifiers:[String]) async throws -> [EscolhaPainel] {
        let itens = itens()
        return identifiers.compactMap { id in itens.first { $0.id == id } }
    }
    func defaultResult() async -> EscolhaPainel? { itens().first }
}
struct ConfigurarPainel: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Escolher painel"
    @Parameter(title:"Painel") var escolha: EscolhaPainel?
}

enum ImagensPainel {
    static let cache = NSCache<NSString,UIImage>()
    static func arte(_ tema:Int, _ tipo:String) -> UIImage? {
        let key = "\(tipo)\(tema)" as NSString
        if let image = cache.object(forKey:key) { return image }
        let image: UIImage?
        if tipo == "fundo" { image = Modelo.tema(tema).imagem() }
        else if let url = Bundle.main.url(forResource:"\(tipo)\(tema)",withExtension:"jpg") {
            image = UIImage(contentsOfFile:url.path)
        } else { image = nil }
        if let image { cache.setObject(image,forKey:key) }
        return image
    }
}
struct FundoPainel: View {
    let modelo: ModeloPainel
    var body: some View {
        GeometryReader { geo in
            ZStack {
                if modelo.fundo != "sem" {
                    modelo.corProfunda
                    Group {
                        switch modelo.fundo {
                        case "cor": Color(hex:modelo.corFundo)
                        case "degrade":
                            LinearGradient(colors:[Color(hex:modelo.corFundo),modelo.corPrincipal,modelo.corProfunda],startPoint:.topLeading,endPoint:.bottomTrailing)
                        default:
                            let foto = modelo.fundo == "foto" ? modelo.fotoFundo.flatMap { UIImage(data:$0) } : ImagensPainel.arte(modelo.tema,"fundo")
                            if let foto {
                                Image(uiImage:foto).resizable().scaledToFill()
                                    .frame(width:geo.size.width,height:geo.size.height).clipped()
                            }
                        }
                    }.opacity(Double(modelo.opacidade)/100)
                    if modelo.fundo == "tema" && modelo.variante != 0 {
                        LinearGradient(colors:[modelo.corPrincipal.opacity(0.56),.clear,modelo.corProfunda.opacity(0.42)],startPoint:.topLeading,endPoint:.bottomTrailing)
                    }
                    LinearGradient(colors:[modelo.corProfunda.opacity(0.12),.clear,modelo.corProfunda.opacity(0.27)],startPoint:.top,endPoint:.bottom)
                }
            }
        }
    }
}
struct VidroPainel: ViewModifier {
    let m: ModeloPainel
    let raio: CGFloat
    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius:raio)
                    .fill(LinearGradient(colors:[m.corPrincipal.opacity(0.62),m.corProfunda.opacity(0.76),m.corPrincipal.opacity(0.43)],startPoint:.topLeading,endPoint:.bottomTrailing))
                    .opacity(max(0.25,Double(m.vidro)/100))
            }
            .overlay {
                RoundedRectangle(cornerRadius:raio)
                    .strokeBorder(LinearGradient(colors:[.white.opacity(0.69),m.brilho.opacity(0.47),.white.opacity(0.11),m.brilho.opacity(0.58)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1)
                    .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius:raio))
    }
}
struct PainelVisual: View {
    let modelo: ModeloPainel
    let dados: DadosPainel
    let data: Date
    let id: String
    var widget = false
    var selecionar: ((String,Int?) -> Void)? = nil
    var mostrarAdesivos = true
    private var m: ModeloPainel { modelo }
    private var tinta: Color { Color(hex:m.corTexto) }
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let u = min(w,h) / 320
            let gap = max(4,8*u), pad = 12*u
            let usable = max(1,h-2*pad-gap*2)
            let topo = usable * (m.moduloBase == "sem" ? 0.45 : 0.35)
            let meio = usable * (m.moduloBase == "sem" ? 0.55 : 0.39)
            let ut = min(u,topo/143)
            let base = usable-topo-meio
            VStack(spacing:gap) {
                HStack(spacing:gap) {
                    acao("dados",nil) { resumo(ut) }
                        .frame(maxWidth:.infinity,maxHeight:.infinity)
                    if m.mostrarPassos { acao("passos",nil) { barra("figure.walk","Passos",dados.passosHoje(data).map { min(Double($0)/Double(m.meta),1) },dados.passosHoje(data).map { "\($0)" },u:u) }.frame(width:w*0.19) }
                    if m.mostrarBrilho { acao("brilho",nil) { barra("sun.max.fill","Brilho",dados.brilho.map { Double($0)/100 },dados.brilho.map { "\($0)%" },u:u) }.frame(width:w*0.19) }
                }.frame(height:topo)
                HStack(spacing:gap) {
                    atalhos(gap,u)
                        .frame(maxWidth:.infinity,maxHeight:.infinity)
                    if m.moduloArte != "sem" {
                        acao("arte",nil) { decoracao(u) }
                            .frame(width:w*0.43)
                    }
                }.frame(height:meio)
                if m.moduloBase != "sem" {
                    acao(m.moduloBase == "musica" ? "musica" : "base",nil) { rodape(u) }.frame(height:base)
                }
            }.padding(pad).frame(width:w,height:h,alignment:.top)
            .foregroundStyle(tinta)
            .fontDesign(m.design)
            .overlay {
                if mostrarAdesivos {
                    ForEach(m.adesivos) { sticker in
                        DesenhoAdesivo(sticker:sticker,cor:m.brilho)
                            .frame(width:w*sticker.escala,height:w*sticker.escala)
                            .rotationEffect(.degrees(sticker.giro))
                            .position(x:w*sticker.x,y:h*sticker.y)
                    }.allowsHitTesting(false)
                }
            }
        }.environment(\.locale,Locale(identifier:"pt_BR"))
    }
    @ViewBuilder func acao<C:View>(_ acao:String,_ slot:Int?,@ViewBuilder conteudo:()->C) -> some View {
        if widget {
            if (acao == "atalho" && slot != nil && m.atalhos[slot!].vazia) || acao == "arte" || acao == "base" {
                conteudo()
            } else { Link(destination:BibliotecaPainel.link(id,acao,slot)) { conteudo() }.buttonStyle(.plain) }
        } else if let selecionar {
            Button { selecionar(acao,slot) } label: { conteudo() }.buttonStyle(.plain)
        } else { conteudo() }
    }
    private var iconeBateria: String {
        guard let b = dados.bateria else { return "bolt" }
        if b >= 88 { return "battery.100percent" }
        if b >= 63 { return "battery.75percent" }
        if b >= 38 { return "battery.50percent" }
        if b >= 13 { return "battery.25percent" }
        return "battery.0percent"
    }
    func resumo(_ u:CGFloat) -> some View {
        VStack(alignment:.leading,spacing:5*u) {
            Text(data,format:.dateTime.weekday(.abbreviated).day().month(.abbreviated))
                .font(.system(size:11*u,weight:.medium)).lineLimit(1)
            Text(data,style:.time).font(.system(size:35*u,weight:.medium,design:m.design))
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.35)
            HStack(spacing:4*u) {
                Image(systemName:iconeBateria).font(.system(size:18*u))
                Text(dados.bateria.map { "\($0)%" } ?? "—").font(.system(size:16*u,weight:.semibold)).lineLimit(1)
                Spacer(minLength:0)
            }
            if let value = dados.bateria {
                GeometryReader { geo in
                    Capsule().fill(.white.opacity(0.16))
                    Capsule().fill(m.brilho).frame(width:geo.size.width*CGFloat(max(0,min(value,100)))/100)
                }.frame(height:3*u)
            }
            if m.mostrarRede {
                Label(dados.rede ?? "Rede —",systemImage:"network").font(.system(size:10*u,weight:.medium)).lineLimit(1)
            }
            if let sistema = dados.sistema {
                Text(sistema).font(.system(size:9*u,weight:.medium)).lineLimit(1)
            }
            if let atualizado = dados.atualizado {
                Text(Calendar.current.isDate(atualizado,inSameDayAs:data) ?
                     "Dados · \(atualizado.formatted(.dateTime.hour().minute()))" :
                     "Dados · \(atualizado.formatted(.dateTime.day().month().hour().minute()))")
                    .font(.system(size:8*u)).lineLimit(1).minimumScaleFactor(0.7).opacity(0.8)
            } else { Text("Toque para atualizar").font(.system(size:8*u)).lineLimit(1) }
        }.padding(9*u).frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.leading)
            .modifier(VidroPainel(m:m,raio:19*u))
    }
    func barra(_ simbolo:String,_ titulo:String,_ nivel:Double?,_ valor:String?,u:CGFloat) -> some View {
        GeometryReader { geo in
            ZStack(alignment:.bottom) {
                if let img = ImagensPainel.arte(m.tema,"capa") {
                    Image(uiImage:img).resizable().scaledToFill().frame(width:geo.size.width,height:geo.size.height).clipped().opacity(0.57)
                }
                if let nivel {
                    Rectangle().fill(LinearGradient(colors:[m.brilho.opacity(0.86),m.corPrincipal.opacity(0.69)],startPoint:.top,endPoint:.bottom))
                        .frame(height:geo.size.height*CGFloat(max(0,min(nivel,1))))
                        .overlay(alignment:.top) { Rectangle().fill(.white.opacity(0.78)).frame(height:1) }
                }
                VStack(spacing:3*u) {
                    Spacer()
                    Image(systemName:simbolo).font(.system(size:20*u,weight:.semibold))
                    Text(valor ?? "—").font(.system(size:12*u,weight:.bold)).lineLimit(1).minimumScaleFactor(0.65)
                    Text(titulo).font(.system(size:9*u,weight:.medium)).lineLimit(1)
                }.padding(.bottom,8*u).frame(maxWidth:.infinity)
                    .shadow(color:.black.opacity(0.47),radius:2)
            }.frame(maxWidth:.infinity,maxHeight:.infinity)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(LinearGradient(colors:[.white.opacity(0.78),m.brilho.opacity(0.25),.white.opacity(0.45)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1))
        }
    }
    func atalhos(_ gap:CGFloat,_ u:CGFloat) -> some View {
        VStack(spacing:gap) {
            ForEach(0..<3,id:\.self) { row in
                HStack(spacing:gap) {
                    ForEach(0..<2,id:\.self) { col in
                        let i = row*2+col
                        acao("atalho",i) {
                            let a = m.atalhos[i]
                            VStack(spacing:2*u) {
                                if !a.vazia || !widget {
                                    if let letra = a.letra { Text(letra).font(.system(size:22*u,weight:.heavy,design:.default)) }
                                    else { Image(systemName:a.simbolo).font(.system(size:19*u,weight:.semibold)) }
                                    if !a.vazia { Text(a.nome).font(.system(size:8*u,weight:.medium)).lineLimit(1).minimumScaleFactor(0.6) }
                                }
                            }.foregroundStyle(a.cor.map { Color(hex:$0) } ?? tinta)
                                .frame(maxWidth:.infinity,maxHeight:.infinity)
                                .modifier(VidroPainel(m:m,raio:a.forma == "pill" ? 40*u : (a.forma == "square" ? 5*u : 13*u)))
                                .opacity(a.vazia && widget ? 0 : 1)
                        }
                    }
                }.frame(maxHeight:.infinity)
            }
        }
    }
    @ViewBuilder func decoracao(_ u:CGFloat) -> some View {
        switch m.moduloArte {
        case "relogio": relogio(u)
        case "calendario":
            CalendarioLumi(data:data,mini:true,cor:m.brilho).padding(7*u)
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                .modifier(VidroPainel(m:m,raio:17*u))
        default:
            GeometryReader { geo in
                let img = m.fotoArte.flatMap { UIImage(data:$0) } ?? ImagensPainel.arte(m.tema,"arte")
                ZStack {
                    m.corProfunda
                    if let img { Image(uiImage:img).resizable().scaledToFill().frame(width:geo.size.width,height:geo.size.height).clipped() }
                }.frame(maxWidth:.infinity,maxHeight:.infinity)
                .modifier(VidroPainel(m:m,raio:17*u))
            }
        }
    }
    func relogio(_ u:CGFloat) -> some View {
        VStack(spacing:6*u) {
            Image(systemName:"clock").font(.system(size:18*u))
            Text(data,style:.time).font(.system(size:27*u,weight:.medium,design:m.design)).lineLimit(1).minimumScaleFactor(0.5)
            Text(data,format:.dateTime.day().month(.abbreviated)).font(.system(size:10*u))
        }.frame(maxWidth:.infinity,maxHeight:.infinity).modifier(VidroPainel(m:m,raio:17*u))
    }
    @ViewBuilder func rodape(_ u:CGFloat) -> some View {
        switch m.moduloBase {
        case "relogio": relogio(u)
        case "calendario":
            CalendarioLumi(data:data,mini:true,cor:m.brilho)
                .padding(6*u).frame(maxWidth:.infinity,maxHeight:.infinity)
                .modifier(VidroPainel(m:m,raio:18*u))
        case "frase":
            Text(m.frase.isEmpty ? "✦" : m.frase).font(.system(size:18*u,weight:.medium,design:m.design))
                .multilineTextAlignment(.center).lineLimit(3).padding(8*u).frame(maxWidth:.infinity,maxHeight:.infinity)
                .modifier(VidroPainel(m:m,raio:18*u))
        default:
            GeometryReader { geo in
                HStack(spacing:12*u) {
                    if let img = ImagensPainel.arte(m.tema,"capa") {
                        Image(uiImage:img).resizable().scaledToFill()
                            .frame(width:max(1,min(geo.size.height-12*u,geo.size.width*0.4)),height:max(1,geo.size.height-12*u)).clipped()
                            .clipShape(RoundedRectangle(cornerRadius:12*u))
                    }
                    VStack(alignment:.leading,spacing:5*u) {
                        HStack {
                            Image(systemName:"music.note").font(.system(size:12*u,weight:.semibold))
                            Text("Música").font(.system(size:10*u,weight:.medium))
                            Spacer(minLength:0)
                        }
                        Text(DadosAtalho.todos.first { $0.id == m.musica }?.nome ?? "Música")
                            .font(.system(size:18*u,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.5)
                        Label("Abrir",systemImage:"arrow.up.right").font(.system(size:10*u,weight:.semibold))
                            .padding(.vertical,5*u).padding(.horizontal,9*u)
                            .background(m.corPrincipal.opacity(0.75),in:Capsule())
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }.padding(6*u).frame(maxWidth:.infinity,maxHeight:.infinity)
                    .modifier(VidroPainel(m:m,raio:18*u))
            }
        }
    }
}

struct DesenhoAdesivo: View {
    let sticker: AdesivoPainel
    let cor: Color
    var body: some View {
        GeometryReader { geo in
            if let data = sticker.foto, let img = UIImage(data:data) {
                Image(uiImage:img).resizable().scaledToFit().frame(width:geo.size.width,height:geo.size.height)
            } else {
                Text(sticker.simbolo).font(.system(size:geo.size.width*0.78)).foregroundStyle(cor)
                    .frame(width:geo.size.width,height:geo.size.height)
                    .shadow(color:cor.opacity(0.52),radius:2)
            }
        }
    }
}

struct EntradaPainel: TimelineEntry {
    let date: Date
    let modelo: ModeloPainel
    let dados: DadosPainel
    let id: String
}
struct ProvedorPainel: AppIntentTimelineProvider {
    func placeholder(in context:Context) -> EntradaPainel {
        EntradaPainel(date:Date(),modelo:.preset(1),dados:DadosPainel(),id:"painel-1")
    }
    func entrada(_ config:ConfigurarPainel) -> EntradaPainel {
        let id = config.escolha?.id ?? "painel-1"
        let modelo = BibliotecaPainel.modelo(id,em:Compartilhado.pasta)
        return EntradaPainel(date:Date(),modelo:modelo ?? .preset(1),dados:BibliotecaPainel.dados(Compartilhado.pasta),id:modelo == nil ? "painel-1" : id)
    }
    func snapshot(for configuration:ConfigurarPainel,in context:Context) async -> EntradaPainel { entrada(configuration) }
    func timeline(for configuration:ConfigurarPainel,in context:Context) async -> Timeline<EntradaPainel> {
        let e = entrada(configuration)
        let inicio = Calendar.current.dateInterval(of:.minute,for:e.date)?.start ?? e.date
        let entries = (0..<60).map { EntradaPainel(date:inicio.addingTimeInterval(Double($0)*60),modelo:e.modelo,dados:e.dados,id:e.id) }
        return Timeline(entries:entries,policy:.after(inicio.addingTimeInterval(3600)))
    }
}
struct WidgetPainelLumi: Widget {
    var familias: [WidgetFamily] {
        var f: [WidgetFamily] = [.systemLarge]
        #if LUMI_XL
        if #available(iOS 27.0, *) { f.append(.systemExtraLargePortrait) }
        #endif
        return f
    }
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind:"LumiPainelPortrait",intent:ConfigurarPainel.self,provider:ProvedorPainel()) { e in
            PainelVisual(modelo:e.modelo,dados:e.dados,data:e.date,id:e.id,widget:true)
                .containerBackground(for:.widget) { FundoPainel(modelo:e.modelo) }
        }
        .configurationDisplayName("Lumi · Painel de Controle")
        .description("Painel personalizável para a tela de início, com atalhos, informações e arte. Disponível em Grande e XL vertical (iOS 27).")
        .supportedFamilies(familias)
        .contentMarginsDisabled()
    }
}
