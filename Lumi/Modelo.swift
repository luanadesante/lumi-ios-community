import AppIntents
import SwiftUI
import UIKit

struct Arquivo: Codable {
    var version: Int
    var widget: Modelo
}

struct Modelo: Codable {
    var name = "Duna"
    var bg = 0
    var kind = 1
    var size = 0
    var font = 1
    var orn = 3
    var shade = "#fff1d3"
    var ink = "#65401d"
    var accent = "#ac793b"
    var glass = 54
    var text = ""
    var photo = ""
    static let nomes = ["Duna","Rosa negra","Coração pop","Sol de vinil","Cristal"]
    static let enfeites = ["","✦","♡","✿","🎀","🦋","🌹","🌙"]
    static func tema(_ i: Int) -> Modelo {
        var m = Modelo()
        m.bg = i
        m.name = nomes[i]
        m.shade = ["#fff1d3","#36051b","#733e88","#162e23","#2966aa"][i]
        m.ink = ["#65401d","#ffe1e2","#fffaff","#ffdfa0","#ffffff"][i]
        m.accent = ["#ac793b","#ff9da4","#feb5ff","#ffbb59","#b3fbff"][i]
        m.orn = [3,6,4,1,5][i]
        m.font = [1,1,3,2,0][i]
        return m
    }
    var valido: Bool {
        (-1...5).contains(bg) && (0...3).contains(kind) && (0...2).contains(size)
        && (0...3).contains(font) && (0...7).contains(orn) && (0...100).contains(glass)
        && name.count <= 64 && text.count <= 48 && photo.utf8.count < 2_500_000
        && [shade,ink,accent].allSatisfy { $0.count == 7 && $0.first == "#" && UInt32($0.dropFirst(),radix:16) != nil }
    }
    func imagem() -> UIImage? {
        if bg == 5 {
            guard photo.hasPrefix("data:image/jpeg;base64,"), let bytes = Data(base64Encoded:String(photo.dropFirst(23))),
                  let img = UIImage(data:bytes), img.size.width <= 1024, img.size.height <= 1024 else { return nil }
            return img
        }
        guard (0...4).contains(bg), let url = Bundle.main.url(forResource:"p\(bg)",withExtension:"webp"),
              let bytes = try? Data(contentsOf:url), let img = UIImage(data:bytes)?.cgImage,
              let piece = img.cropping(to:kind == 0 ? [CGRect(x:28,y:111,width:181,height:194), CGRect(x:241,y:86,width:179,height:214), CGRect(x:25,y:83,width:196,height:201), CGRect(x:26,y:123,width:194,height:202), CGRect(x:21,y:98,width:199,height:196)][bg] : CGRect(x:1335,y:3,width:435,height:880)) else {return nil}
        return UIImage(cgImage:piece)
    }
}
enum Compartilhado {
    static var pasta: URL? {
        let info = Bundle.main.infoDictionary ?? [:]
        var grupos: [String] = []
        // AltStore can rename a group when re-signing the app.
        if let alt = info["ALTAppGroups"] as? [String] { grupos += alt }
        if let alt = info["ALTAppGroups"] as? [String:String] { grupos += Array(alt.values) }
        if let alt = info["ALTAppGroups"] as? String { grupos.append(alt) }
        if let grupo = info["LumiGroup"] as? String { grupos.append(grupo) }
        for grupo in grupos where grupo.hasPrefix("group.") {
            if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: grupo) { return url }
        }
        return nil
    }
    static func arquivo(_ size: Int) -> URL? {
        pasta?.appendingPathComponent("widget-\(size).json")
    }
    static func ler(_ size: Int) -> Modelo? {
        guard let url = arquivo(size), let data = try? Data(contentsOf:url),
              let item = try? JSONDecoder().decode(Modelo.self,from:data),item.valido else {return nil}
        return item
    }
}

struct RegistroLumi: Codable, Identifiable {
    let id: String
    let nome: String
    let tamanho: Int
}

enum BibliotecaLumi {
    static var local: URL {
        FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("Lumi",isDirectory:true)
    }
    static func lista(_ pasta: URL?) -> [RegistroLumi] {
        guard let pasta, let bytes = try? Data(contentsOf:pasta.appendingPathComponent("colecao.json")),
              let itens = try? JSONDecoder().decode([RegistroLumi].self,from:bytes) else { return [] }
        return itens.filter { UUID(uuidString:$0.id) != nil && (0...2).contains($0.tamanho) }
    }
    static func modelo(_ id: String, em pasta: URL?) -> Modelo? {
        guard UUID(uuidString:id) != nil, let pasta,
              let bytes = try? Data(contentsOf:pasta.appendingPathComponent("criacao-\(id).json")),
              let modelo = try? JSONDecoder().decode(Modelo.self,from:bytes), modelo.valido else { return nil }
        return modelo
    }
    static func gravar(_ modelo: Modelo, id: String, em pasta: URL) throws {
        try FileManager.default.createDirectory(at:pasta,withIntermediateDirectories:true)
        let lista = [RegistroLumi(id:id,nome:modelo.name,tamanho:modelo.size)] + self.lista(pasta).filter { $0.id != id }
        try JSONEncoder().encode(modelo).write(to:pasta.appendingPathComponent("criacao-\(id).json"),options:.atomic)
        try JSONEncoder().encode(lista).write(to:pasta.appendingPathComponent("colecao.json"),options:.atomic)
    }
    static func salvar(_ modelo: Modelo, id: String) throws -> Bool {
        try gravar(modelo,id:id,em:local)
        guard let pasta = Compartilhado.pasta else { return false }
        do {
            try gravar(modelo,id:id,em:pasta)
            try JSONEncoder().encode(modelo).write(to:pasta.appendingPathComponent("widget-\(modelo.size).json"),options:.atomic)
            return true
        } catch { return false }
    }
    static func excluir(_ id: String) {
        guard UUID(uuidString:id) != nil else { return }
        let pastas = [local] + (Compartilhado.pasta.map { [$0] } ?? [])
        for pasta in pastas {
            let novos = lista(pasta).filter { $0.id != id }
            try? JSONEncoder().encode(novos).write(to:pasta.appendingPathComponent("colecao.json"),options:.atomic)
            try? FileManager.default.removeItem(at:pasta.appendingPathComponent("criacao-\(id).json"))
        }
    }
    static func preset(_ id: String) -> Modelo? {
        let parts = id.split(separator:"-")
        guard parts.count == 3, parts[0] == "preset", let tema = Int(parts[1]),
              Modelo.nomes.indices.contains(tema), let kind = Int(parts[2]), (0...3).contains(kind) else { return nil }
        var modelo = Modelo.tema(tema)
        modelo.kind = kind
        if kind == 0 { modelo.glass = 0; modelo.orn = 0 }
        return modelo
    }
}
extension Color {
    init(hex: String) {
        let n = UInt32(hex.dropFirst(),radix:16) ?? 0
        self.init(red:Double((n >> 16) & 255)/255,green:Double((n >> 8) & 255)/255,blue:Double(n & 255)/255)
    }
}
struct Fundo: View {
    let modelo: Modelo
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(hex:modelo.shade)
                if let image = modelo.imagem() {
                    Image(uiImage:image).resizable().scaledToFill()
                        .frame(width:geo.size.width,height:geo.size.height,alignment:modelo.bg == 5 ? .center : .bottom)
                        .clipped()
                }
            }
        }
    }
}
struct Conteudo: View {
    let modelo: Modelo
    let data: Date
    var body: some View {
        GeometryReader { geo in
            let u = min(geo.size.width,geo.size.height)
            let design: Font.Design = [.default,.serif,.monospaced,.rounded][modelo.font]
            ZStack(alignment:.topTrailing) {
                VStack(spacing:u*0.023) {
                    if modelo.kind == 1 {
                        Text(data,format:.dateTime.hour(.twoDigits(amPM:.omitted)).minute())
                            .font(.system(size:u*0.24,weight:.medium,design:design)).lineLimit(1)
                    }
                    if modelo.kind == 2 {
                        Text(data,format:.dateTime.day()).font(.system(size:u*0.25,weight:.medium,design:design))
                    }
                    if modelo.kind == 3 {
                        CalendarioLumi(data:data,mini:u < 145,cor:Color(hex:modelo.accent))
                    }
                    if modelo.kind == 1 || modelo.kind == 2 {
                        Text(data,format:.dateTime.weekday(.abbreviated).day().month(.abbreviated))
                            .font(.system(size:u*0.075,design:design)).lineLimit(1)
                    }
                    if !modelo.text.isEmpty {
                        Text(modelo.text).font(.system(size:u*0.105,weight:.semibold,design:design)).lineLimit(2)
                    }
                }
                .multilineTextAlignment(.center).minimumScaleFactor(0.55)
                .foregroundStyle(Color(hex:modelo.ink)).padding(u*0.04)
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                .background {
                    if modelo.glass > 0 {
                        RoundedRectangle(cornerRadius:u*0.135).fill(Color(hex:modelo.shade).opacity(Double(modelo.glass)/100))
                            .overlay(RoundedRectangle(cornerRadius:u*0.135).stroke(.white.opacity(0.43),lineWidth:1))
                    }
                }.padding(u*0.1)
                Text(Modelo.enfeites[modelo.orn]).font(.system(size:u*0.15)).foregroundStyle(Color(hex:modelo.accent)).padding(u*0.04)
            }
        }.environment(\.locale,Locale(identifier:"pt_BR"))
    }
}

struct CalendarioLumi: View {
    let data: Date
    let mini: Bool
    let cor: Color
    private var calendar: Calendar { var c = Calendar(identifier:.gregorian); c.locale = Locale(identifier:"pt_BR"); c.firstWeekday = 1; return c }
    private var inicio: Date { calendar.dateInterval(of:.month,for:data)?.start ?? data }
    private var antes: Int { calendar.component(.weekday,from:inicio) - 1 }
    private var dias: Int { calendar.range(of:.day,in:.month,for:data)?.count ?? 30 }
    private var dia: Int { calendar.component(.day,from:data) }
    var body: some View {
        VStack(spacing:mini ? 2 : 4) {
            Text(data,format:.dateTime.month(.wide).year()).font(.system(size:mini ? 9 : 13,weight:.semibold)).lineLimit(1)
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:0),count:7),spacing:mini ? 1 : 3) {
                ForEach(Array(["D","S","T","Q","Q","S","S"].enumerated()),id:\.offset) { item in
                    Text(item.element).fontWeight(.semibold).opacity(0.65)
                }
                ForEach(0..<(antes+dias),id:\.self) { i in
                    if i < antes { Text(" ") }
                    else {
                        Text("\(i-antes+1)").frame(maxWidth:.infinity)
                            .background { if i-antes+1 == dia { Circle().fill(cor.opacity(0.55)) } }
                            .fontWeight(i-antes+1 == dia ? .bold : .regular)
                    }
                }
            }.font(.system(size:mini ? 8 : 11,design:.rounded)).monospacedDigit()
        }.environment(\.locale,Locale(identifier:"pt_BR"))
    }
}

@available(iOS 18.0, *)
enum TemaLumi: String, AppEnum {
    case minimalista, dark, y2k, retro, cristal
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Tema do Lumi"
    static var caseDisplayRepresentations: [TemaLumi: DisplayRepresentation] = [
        .minimalista: "Minimalista · Duna", .dark: "Dark · Rosa negra",
        .y2k: "Y2K · Coração pop", .retro: "Retrô · Sol de vinil",
        .cristal: "Liquid Glass · Cristal"
    ]
    var indice: Int {
        switch self {
        case .minimalista: return 0
        case .dark: return 1
        case .y2k: return 2
        case .retro: return 3
        case .cristal: return 4
        }
    }
    var simbolo: String {
        ["leaf.fill","moon.stars.fill","heart.fill","sun.max.fill","drop.fill"][indice]
    }
}

@available(iOS 18.0, *)
struct EscolherTema: ControlConfigurationIntent {
    static var title: LocalizedStringResource = "Escolher tema do Lumi"
    @Parameter(title: "Tema", default: TemaLumi.dark) var tema: TemaLumi
}

@available(iOS 18.0, *)
struct AbrirTema: AppIntent {
    static var title: LocalizedStringResource = "Abrir tema no Lumi"
    static var openAppWhenRun: Bool { true }
    @Parameter(title: "Tema") var tema: TemaLumi
    init() {}
    init(tema: TemaLumi) { self.tema = tema }
    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(tema.indice, forKey: "lumiTemaPendente")
        return .result()
    }
}

// Each installed widget can select a different saved creation or a built-in design.
struct EscolhaLumi: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Widget do Lumi"
    static var defaultQuery = ConsultaLumi()
    let id: String
    let nome: String
    let detalhe: String
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title:"\(nome)",subtitle:"\(detalhe)")
    }
}
struct ConsultaLumi: EntityQuery {
    func itens() -> [EscolhaLumi] {
        let salvos = BibliotecaLumi.lista(Compartilhado.pasta).map {
            EscolhaLumi(id:$0.id,nome:$0.nome,detalhe:["Pequeno","Médio","Grande"][$0.tamanho])
        }
        let modelos = Modelo.nomes.indices.flatMap { i in
            [EscolhaLumi(id:"preset-\(i)-1",nome:Modelo.nomes[i],detalhe:"Relógio"),
             EscolhaLumi(id:"preset-\(i)-3",nome:Modelo.nomes[i],detalhe:"Calendário"),
             EscolhaLumi(id:"preset-\(i)-0",nome:Modelo.nomes[i],detalhe:"Arte decorativa")]
        }
        return salvos + modelos
    }
    func suggestedEntities() async throws -> [EscolhaLumi] { itens() }
    func entities(for identifiers: [String]) async throws -> [EscolhaLumi] {
        let lista = itens()
        return identifiers.compactMap { id in lista.first { $0.id == id } }
    }
    func defaultResult() async -> EscolhaLumi? { itens().first }
}
struct ConfigurarWidgetLumi: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Escolher widget do Lumi"
    @Parameter(title:"Widget") var escolha: EscolhaLumi?
}
