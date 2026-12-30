import SwiftUI
import WidgetKit
import UniformTypeIdentifiers
import PhotosUI
import UIKit

@main struct LumiApp: App {
    var body: some Scene { WindowGroup { CatalogoLumi().environment(\.locale,Locale(identifier:"pt_BR")).preferredColorScheme(.light) } }
}

private let tinta = Color(hex:"#19242D")
private let aqua = Color(hex:"#007F88")
private let gelo = Color(hex:"#E5F6F7")
private let papel = Color(hex:"#F6F8FB")
private let estilos = ["Minimalista","Dark","Y2K","Retrô","Liquid Glass"]
private let tamanhosLumi = ["Pequeno","Médio","Grande"]

enum PecaLumi: Int, CaseIterable, Identifiable {
    case inicio, bloqueio, painel, relogio
    var id: Int { rawValue }
    var nome: String { ["Tela de início","Tela de bloqueio","Painel de controle","Relógio"][rawValue] }
    var curto: String { ["Início","Bloqueio","Painéis","Relógios"][rawValue] }
    var simbolo: String { ["square.grid.2x2","lock","switch.2","clock"][rawValue] }
}

enum ArteLumi {
    private static let cache = NSCache<NSString,UIImage>()
    static func imagem(_ tema: Int, _ faixa: Int) -> UIImage? {
        let chave = "p\(tema)-\(faixa)" as NSString
        if let item = cache.object(forKey:chave) { return item }
        guard (0...4).contains(tema), (0...3).contains(faixa),
              let url = Bundle.main.url(forResource:"p\(tema)",withExtension:"webp"),
              let img = UIImage(contentsOfFile:url.path)?.cgImage else { return nil }
        let w = img.width / 4
        let rect = CGRect(x:faixa*w+3,y:3,width:w-6,height:img.height-6)
        guard let recorte = img.cropping(to:rect) else { return nil }
        let result = UIImage(cgImage:recorte)
        cache.setObject(result,forKey:chave)
        return result
    }
    static func painelDark() -> UIImage? {
        guard let url = Bundle.main.url(forResource:"rubi",withExtension:"webp") else { return nil }
        return UIImage(contentsOfFile:url.path)
    }
}

struct ArteView: View {
    let tema: Int
    let faixa: Int
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(hex:Modelo.tema(tema).shade)
                if let img = ArteLumi.imagem(tema,faixa) {
                    Image(uiImage:img).resizable().scaledToFill()
                        .frame(width:geo.size.width,height:geo.size.height).clipped()
                }
            }
        }
    }
}

struct AmostraLumi: View {
    let modelo: Modelo
    var body: some View {
        TimelineView(.everyMinute) { instante in
            Conteudo(modelo:modelo,data:instante.date)
                .background { Fundo(modelo:modelo) }
        }
        .aspectRatio(modelo.size == 1 ? 2.08 : 1,contentMode:.fit)
        .clipShape(RoundedRectangle(cornerRadius:modelo.size == 1 ? 22 : 25))
        .overlay(RoundedRectangle(cornerRadius:modelo.size == 1 ? 22 : 25).stroke(.white.opacity(0.42),lineWidth:1))
        .shadow(color:.black.opacity(0.10),radius:9,y:4)
    }
}

struct BotaoLumi: View {
    let titulo: String
    var simbolo: String? = nil
    let acao: () -> Void
    var body: some View {
        Button(action:acao) {
            HStack(spacing:8) {
                if let simbolo { Image(systemName:simbolo) }
                Text(titulo).fontWeight(.semibold)
            }.font(.system(size:16)).foregroundStyle(.white)
                .frame(maxWidth:.infinity).padding(.vertical,16)
                .background(tinta,in:Capsule())
        }.buttonStyle(.plain)
    }
}
struct RotuloSecao: View {
    let nome: String
    var acao: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(nome).font(.system(size:23,weight:.bold,design:.default)).tracking(-0.7).foregroundStyle(tinta)
            Spacer()
            if let acao { Button("Ver todos",action:acao).font(.subheadline.weight(.medium)).foregroundStyle(aqua) }
        }
    }
}
struct ChipLumi: View {
    let nome: String
    let selecionado: Bool
    let acao: () -> Void
    var body: some View {
        Button(action:acao) {
            Text(nome).font(.system(size:13,weight:selecionado ? .semibold : .medium))
                .lineLimit(1).padding(.horizontal,14).padding(.vertical,10)
                .foregroundStyle(selecionado ? tinta : .secondary)
                .background(selecionado ? gelo : Color.clear,in:Capsule())
                .overlay(Capsule().stroke(selecionado ? .white.opacity(0.9) : Color.clear,lineWidth:1))
        }.buttonStyle(.plain)
    }
}
struct PreviewPeca: View {
    let tema: Int
    let peca: PecaLumi
    var body: some View {
        if peca == .relogio {
            AmostraLumi(modelo:Modelo.tema(tema))
        } else if peca == .painel {
            AmostraPainel(m:.preset(tema))
        } else {
            ArteView(tema:tema,faixa:peca.rawValue).aspectRatio(0.5,contentMode:.fit)
                .clipShape(RoundedRectangle(cornerRadius:22))
        }
    }
}

private enum RotaLumi: Identifiable {
    case pacote(Int,PecaLumi)
    case editor(Modelo,String?)
    case painel(ModeloPainel,String?)
    case dadosPainel(ModeloPainel,String)
    case fundo(Int)
    case ajuda
    var id: String {
        switch self {
        case .pacote(let t,let p): return "p\(t)-\(p.rawValue)"
        case .editor(_,let id): return "editor-\(id ?? "novo")"
        case .painel(let m,let id): return "painel-\(id ?? String(m.tema))"
        case .dadosPainel(_,let acao): return "dados-painel-\(acao)"
        case .fundo(let t): return "f\(t)"
        case .ajuda: return "ajuda"
        }
    }
}

struct CatalogoLumi: View {
    @State private var tab = 0
    @State private var filtro = 0
    @State private var parte: PecaLumi = .inicio
    @State private var tipoWidget = 1
    @State private var busca = ""
    @State private var buscando = false
    @State private var somenteFavoritos = false
    @State private var rota: RotaLumi?
    @StateObject private var sensorPainel = SensorPainel()
    @State private var paineis = BibliotecaPainel.lista(BibliotecaLumi.local)
    @State private var avisoPainel = ""
    @State private var registros: [RegistroLumi] = BibliotecaLumi.lista(BibliotecaLumi.local)
    @AppStorage("lumiFavoritos") private var favoritos = ""
    @AppStorage("lumiCombinacao") private var combinacao = "-1,-1,-1,-1"
    @AppStorage("lumiTemaPendente") private var pendente = -1
    @Environment(\.scenePhase) private var fase
    private let colunas = [GridItem(.flexible(),spacing:13),GridItem(.flexible(),spacing:13)]
    private let abas = ["Início","Widgets","Pacotes","Fundos","Perfil"]
    private let icones = ["house","square.grid.2x2","square.3.layers.3d","photo.on.rectangle","person.crop.circle"]

    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:22) {
                cabecalho
                if buscando {
                    TextField("Buscar widgets ou pacotes",text:$busca)
                        .padding(13).background(papel,in:RoundedRectangle(cornerRadius:16))
                }
                if buscando || somenteFavoritos {
                    RotuloSecao(nome:somenteFavoritos ? "Favoritos" : "Resultados")
                    gradePacotes(todosFiltrados,peca:.inicio)
                    if todosFiltrados.isEmpty { Text("Nenhum pacote encontrado.").foregroundStyle(.secondary) }
                } else {
                    switch tab {
                    case 0: inicio
                    case 1: widgets
                    case 2: pacotes
                    case 3: fundos
                    default: perfil
                    }
                }
            }.padding(.horizontal,19).padding(.top,8).padding(.bottom,18)
        }
        .background(Color.white)
        .safeAreaInset(edge:.bottom,spacing:0) { barra }
        .sheet(item:$rota,onDismiss:{ atualizarBibliotecas() }) { destino in
            switch destino {
            case .pacote(let tema,let peca): DetalhePacote(tema:tema,peca:peca,sensor:sensorPainel)
            case .editor(let modelo,let id): Editor(modelo:modelo,id:id)
            case .painel(let modelo,let id): EditorPainel(modelo:modelo,id:id,sensor:sensorPainel)
            case .dadosPainel(let modelo,let acao): TelaDadosPainel(modelo:modelo,acao:acao,sensor:sensorPainel)
            case .fundo(let tema): DetalheFundo(tema:tema)
            case .ajuda: GuiaLumi()
            }
        }
        .onChange(of:pendente,initial:true) { _, _ in abrirPendente() }
        .onChange(of:fase) { _, atual in if atual == .active { abrirPendente(); atualizarBibliotecas(); sensorPainel.ativar() } }
        .task { sensorPainel.ativar() }
        .onOpenURL { url in abrirLinkPainel(url) }
        .alert("Lumi",isPresented:Binding(get:{!avisoPainel.isEmpty},set:{if !$0 { avisoPainel = "" }})) { Button("OK") { avisoPainel = "" } } message: { Text(avisoPainel) }
    }

    func atualizarBibliotecas() {
        registros = BibliotecaLumi.lista(BibliotecaLumi.local)
        paineis = BibliotecaPainel.lista(BibliotecaLumi.local)
    }
    func abrirLinkPainel(_ url:URL) {
        guard url.scheme == "lumi-community-panel", url.host == "action",
              let itens = URLComponents(url:url,resolvingAgainstBaseURL:false)?.queryItems,
              let id = itens.first(where:{$0.name == "id"})?.value,
              let acao = itens.first(where:{$0.name == "acao"})?.value,
              let modelo = BibliotecaPainel.modelo(id,em:BibliotecaLumi.local) ?? BibliotecaPainel.modelo(id,em:Compartilhado.pasta) else { return }
        if acao == "atalho",
           let s = itens.first(where:{$0.name == "slot"})?.value,let i = Int(s), modelo.atalhos.indices.contains(i) {
            abrirAtalho(modelo.atalhos[i])
        } else if acao == "musica" {
            abrirAtalho(AtalhoPainel(app:modelo.musica))
        } else if ["dados","passos","brilho"].contains(acao) {
            rota = .dadosPainel(modelo,acao)
        }
    }
    func abrirAtalho(_ item:AtalhoPainel) {
        guard let url = item.url else { return }
        UIApplication.shared.open(url,options:[:]) { sucesso in
            if !sucesso, let alternativa = item.fallback, alternativa != url, alternativa.scheme == "https" {
                UIApplication.shared.open(alternativa,options:[:]) { aberto in
                    if !aberto { avisoPainel = "Não consegui abrir \(item.nome)." }
                }
            } else if !sucesso { avisoPainel = "Não consegui abrir \(item.nome)." }
        }
    }
    func abrirPendente() {
        guard Modelo.nomes.indices.contains(pendente) else { return }
        let tema = pendente
        pendente = -1
        rota = .editor(Modelo.tema(tema),nil)
    }
    var todosFiltrados: [Int] {
        let q = busca.trimmingCharacters(in:.whitespacesAndNewlines)
        return Array(estilos.indices).filter { i in
            (!somenteFavoritos || eFavorito(i)) &&
                (q.isEmpty || estilos[i].localizedStandardContains(q) || Modelo.nomes[i].localizedStandardContains(q))
        }
    }
    func eFavorito(_ i: Int) -> Bool { favoritos.split(separator:",").contains(Substring(String(i))) }
    func ir(_ i: Int) { tab = i; buscando = false; somenteFavoritos = false; busca = "" }

    var cabecalho: some View {
        HStack(spacing:10) {
            Button { ir(0) } label: {
                HStack(spacing:7) {
                    Image("Marca").resizable().scaledToFit().frame(width:39,height:39)
                    Text("Lumi").font(.system(size:33,weight:.heavy)).tracking(-1.8).foregroundStyle(.black)
                }
            }.buttonStyle(.plain)
            Spacer()
            Button { buscando.toggle(); somenteFavoritos = false; busca = "" } label: {
                Image(systemName:buscando ? "xmark" : "magnifyingglass").font(.system(size:20,weight:.medium))
                    .frame(width:43,height:43).background(.ultraThinMaterial,in:Circle())
                    .overlay(Circle().stroke(.white,lineWidth:1)).shadow(color:.black.opacity(0.09),radius:6,y:3)
            }.foregroundStyle(tinta).accessibilityLabel("Buscar")
            Button { somenteFavoritos.toggle(); buscando = false; busca = "" } label: {
                Image(systemName:somenteFavoritos ? "heart.fill":"heart").font(.system(size:20,weight:.medium))
                    .frame(width:43,height:43).background(.ultraThinMaterial,in:Circle())
                    .overlay(Circle().stroke(.white,lineWidth:1)).shadow(color:.black.opacity(0.09),radius:6,y:3)
            }.foregroundStyle(somenteFavoritos ? aqua : tinta).accessibilityLabel("Favoritos")
        }
    }
    var barra: some View {
        HStack(spacing:1) {
            ForEach(0..<5,id:\.self) { i in
                Button { ir(i) } label: {
                    VStack(spacing:5) {
                        Image(systemName:icones[i]).font(.system(size:21,weight:.medium))
                        Text(abas[i]).font(.system(size:10,weight:.medium)).lineLimit(1)
                    }.foregroundStyle(tab == i && !buscando && !somenteFavoritos ? tinta : tinta.opacity(0.8))
                        .frame(maxWidth:.infinity).padding(.vertical,8)
                        .background { if tab == i && !buscando && !somenteFavoritos { Capsule().fill(gelo.opacity(0.95)).overlay(Capsule().stroke(.white,lineWidth:1)) } }
                }.buttonStyle(.plain)
            }
        }.padding(5).background(.regularMaterial,in:Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.95),lineWidth:1.2))
            .shadow(color:.black.opacity(0.13),radius:13,y:4)
            .padding(.horizontal,14).padding(.vertical,6)
    }

    var inicio: some View {
        VStack(alignment:.leading,spacing:20) {
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:1) {
                    ForEach(0..<3,id:\.self) { i in
                        ChipLumi(nome:["Para você","Tela de início","Tela bloqueada"][i],selecionado:filtro == i) { filtro = i }
                    }
                }
            }
            if filtro == 0 {
                hero
                RotuloSecao(nome:"Widgets em destaque") { ir(1) }
                HStack(alignment:.top,spacing:11) {
                    ForEach([1,2,4],id:\.self) { i in miniWidget(i,kind:1) }
                }
                RotuloSecao(nome:"Pacotes") { ir(2) }
                gradePacotes(Array(estilos.indices),peca:.inicio)
            } else {
                let p: PecaLumi = filtro == 1 ? .inicio : .bloqueio
                RotuloSecao(nome:p.nome)
                gradePacotes(Array(estilos.indices),peca:p)
            }
        }
    }
    var hero: some View {
        Button { rota = .pacote(4,.inicio) } label: {
            ZStack {
                ArteView(tema:4,faixa:3)
                LinearGradient(colors:[Color(hex:"#EFFBFF").opacity(0.96),Color(hex:"#D1EDFF").opacity(0.38),.clear],startPoint:.leading,endPoint:.trailing)
                HStack(spacing:8) {
                    VStack(alignment:.leading,spacing:7) {
                        Text("Liquid Glass").font(.subheadline.weight(.medium)).foregroundStyle(tinta.opacity(0.8))
                        Text("Cristal").font(.system(size:36,weight:.bold)).tracking(-1.8)
                        HStack(spacing:6) { Text("Explorar pacote"); Image(systemName:"chevron.right").font(.caption.bold()) }
                            .font(.system(size:13,weight:.semibold)).padding(.vertical,10).padding(.horizontal,13)
                            .background(.ultraThinMaterial,in:Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.9),lineWidth:1))
                    }.foregroundStyle(tinta)
                    Spacer(minLength:1)
                    AmostraLumi(modelo:Modelo.tema(4)).frame(width:108).rotationEffect(.degrees(-6))
                }.padding(19)
            }.frame(height:175).clipShape(RoundedRectangle(cornerRadius:28))
                .overlay(RoundedRectangle(cornerRadius:28).stroke(.white.opacity(0.85),lineWidth:1.5))
                .shadow(color:Color(hex:"#5277A8").opacity(0.18),radius:10,y:5)
        }.buttonStyle(.plain)
    }
    func miniWidget(_ i: Int, kind: Int) -> some View {
        var m = Modelo.tema(i)
        m.kind = kind
        if kind == 0 { m.glass = 0; m.orn = 0 }
        return Button { rota = .editor(m,nil) } label: {
            VStack(spacing:8) {
                AmostraLumi(modelo:m)
                Text(m.name).font(.system(size:12,weight:.medium)).foregroundStyle(tinta).lineLimit(1)
            }.frame(maxWidth:.infinity)
        }.buttonStyle(.plain)
    }
    func gradePacotes(_ ids: [Int], peca: PecaLumi) -> some View {
        LazyVGrid(columns:colunas,alignment:.leading,spacing:21) {
            ForEach(ids,id:\.self) { i in
                Button { rota = .pacote(i,peca) } label: {
                    VStack(alignment:.leading,spacing:7) {
                        ZStack(alignment:.topTrailing) {
                            if peca == .relogio {
                                AmostraLumi(modelo:Modelo.tema(i))
                            } else if peca == .painel {
                                AmostraPainel(m:.preset(i))
                            } else {
                                ArteView(tema:i,faixa:peca.rawValue)
                                    .aspectRatio(0.65,contentMode:.fit)
                                    .clipShape(RoundedRectangle(cornerRadius:23))
                            }
                            if eFavorito(i) {
                                Image(systemName:"heart.fill").font(.caption)
                                    .foregroundStyle(aqua).padding(9).background(.regularMaterial,in:Circle()).padding(8)
                            }
                        }
                        Text(estilos[i]).font(.system(size:17,weight:.semibold)).foregroundStyle(tinta)
                        Text(Modelo.nomes[i]).font(.system(size:13)).foregroundStyle(.secondary)
                    }.frame(maxWidth:.infinity,alignment:.leading)
                }.buttonStyle(.plain)
            }
        }
    }
    var widgets: some View {
        VStack(alignment:.leading,spacing:19) {
            RotuloSecao(nome:"Widgets")
            HStack(spacing:12) {
                Button { rota = .editor(Modelo(name:"Meu widget",bg:-1,kind:0,orn:0,glass:20),nil) } label: {
                    VStack(alignment:.leading,spacing:13) {
                        Image(systemName:"plus.circle.fill").font(.system(size:24))
                        Text("Criar do zero").font(.headline).lineLimit(1)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(15)
                        .background(gelo,in:RoundedRectangle(cornerRadius:20))
                }.buttonStyle(.plain)
                Button { rota = .ajuda } label: {
                    VStack(alignment:.leading,spacing:13) {
                        Image(systemName:"hand.tap").font(.system(size:24))
                        Text("Como instalar").font(.headline).lineLimit(1)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(15)
                        .background(Color(hex:"#F1EAFB"),in:RoundedRectangle(cornerRadius:20))
                }.buttonStyle(.plain)
            }.foregroundStyle(tinta)
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:1) {
                    ChipLumi(nome:"Painéis XL",selecionado:tipoWidget == 4) { tipoWidget = 4 }
                    ChipLumi(nome:"Relógios",selecionado:tipoWidget == 1) { tipoWidget = 1 }
                    ChipLumi(nome:"Calendários",selecionado:tipoWidget == 3) { tipoWidget = 3 }
                    ChipLumi(nome:"Decoração",selecionado:tipoWidget == 0) { tipoWidget = 0 }
                }
            }
            LazyVGrid(columns:colunas,spacing:18) {
                ForEach(Array(estilos.indices),id:\.self) { i in
                    if tipoWidget == 4 {
                        Button { rota = .painel(.preset(i),nil) } label: {
                            VStack(alignment:.leading,spacing:7) {
                                AmostraPainel(m:.preset(i))
                                Text(Modelo.nomes[i]).font(.headline).foregroundStyle(tinta)
                                Text("Painel · XL vertical").font(.caption).foregroundStyle(.secondary)
                            }
                        }.buttonStyle(.plain)
                    } else { miniWidget(i,kind:tipoWidget) }
                }
            }
        }
    }
    var pacotes: some View {
        VStack(alignment:.leading,spacing:16) {
            RotuloSecao(nome:"Pacotes")
            Text("Escolha peças de um estilo ou combine seus favoritos.").font(.subheadline).foregroundStyle(.secondary)
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:2) {
                    ForEach(PecaLumi.allCases) { p in ChipLumi(nome:p.curto,selecionado:parte == p) { parte = p } }
                }
            }
            gradePacotes(Array(estilos.indices),peca:parte)
        }
    }
    var fundos: some View {
        VStack(alignment:.leading,spacing:17) {
            RotuloSecao(nome:"Fundos")
            LazyVGrid(columns:colunas,spacing:19) {
                ForEach(Array(estilos.indices),id:\.self) { i in
                    Button { rota = .fundo(i) } label: {
                        VStack(alignment:.leading,spacing:8) {
                            ArteView(tema:i,faixa:3).aspectRatio(0.55,contentMode:.fit).clipShape(RoundedRectangle(cornerRadius:22))
                            Text(Modelo.nomes[i]).font(.headline).foregroundStyle(tinta)
                        }
                    }.buttonStyle(.plain)
                }
            }
        }
    }
    var perfil: some View {
        VStack(alignment:.leading,spacing:16) {
            RotuloSecao(nome:"Minhas criações")
            if registros.isEmpty {
                VStack(alignment:.leading,spacing:11) {
                    Text("Seu cantinho começa aqui.").font(.headline)
                    Text("Crie e salve seus widgets para escolher na tela de início.").font(.subheadline).foregroundStyle(.secondary)
                    BotaoLumi(titulo:"Criar widget",simbolo:"plus") { ir(1) }
                }.padding(17).background(papel,in:RoundedRectangle(cornerRadius:23))
            } else {
                LazyVGrid(columns:colunas,spacing:18) {
                    ForEach(registros) { item in
                        if let m = BibliotecaLumi.modelo(item.id,em:BibliotecaLumi.local) {
                            Button { rota = .editor(m,item.id) } label: {
                                VStack(alignment:.leading,spacing:7) {
                                    AmostraLumi(modelo:m)
                                    Text(m.name).font(.headline).lineLimit(1).foregroundStyle(tinta)
                                    Text(tamanhosLumi[m.size]).font(.caption).foregroundStyle(.secondary)
                                }
                            }.buttonStyle(.plain)
                            .contextMenu {
                                Button(role:.destructive) { BibliotecaLumi.excluir(item.id); WidgetCenter.shared.reloadAllTimelines(); registros = BibliotecaLumi.lista(BibliotecaLumi.local) } label: { Label("Excluir",systemImage:"trash") }
                            }
                        }
                    }
                }
            }
            RotuloSecao(nome:"Meus painéis")
            if paineis.isEmpty {
                Button { tipoWidget = 4; ir(1) } label: {
                    Label("Personalizar painel XL",systemImage:"plus.circle.fill")
                        .font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity,alignment:.leading)
                        .padding(16).background(gelo,in:RoundedRectangle(cornerRadius:17))
                }.foregroundStyle(tinta)
            } else {
                LazyVGrid(columns:colunas,spacing:18) {
                    ForEach(paineis) { item in
                        if let m = BibliotecaPainel.modelo(item.id,em:BibliotecaLumi.local) {
                            Button { rota = .painel(m,item.id) } label: {
                                VStack(alignment:.leading,spacing:7) {
                                    AmostraPainel(m:m,dados:sensorPainel.dados)
                                    Text(m.nome).font(.headline).lineLimit(1).foregroundStyle(tinta)
                                    Text("Painel XL").font(.caption).foregroundStyle(.secondary)
                                }
                            }.buttonStyle(.plain)
                            .contextMenu {
                                Button(role:.destructive) {
                                    BibliotecaPainel.excluir(item.id); atualizarBibliotecas()
                                    WidgetCenter.shared.reloadTimelines(ofKind:"LumiPainelPortrait")
                                } label: { Label("Excluir painel",systemImage:"trash") }
                            }
                        }
                    }
                }
            }
            RotuloSecao(nome:"Minha combinação")
            VStack(spacing:0) {
                ForEach(PecaLumi.allCases) { p in
                    let escolhido = escolha(p)
                    Button {
                        if let escolhido { rota = .pacote(escolhido,p) }
                        else { parte = p; ir(2) }
                    } label: {
                        HStack(spacing:12) {
                            if let escolhido {
                                ArteView(tema:escolhido,faixa:p == .relogio ? 3 : p.rawValue)
                                    .frame(width:50,height:59).clipShape(RoundedRectangle(cornerRadius:12))
                            } else {
                                Image(systemName:p.simbolo).frame(width:50,height:59).foregroundStyle(aqua)
                                    .background(gelo,in:RoundedRectangle(cornerRadius:12))
                            }
                            VStack(alignment:.leading,spacing:4) {
                                Text(p.nome).font(.subheadline.weight(.semibold)).foregroundStyle(tinta)
                                Text(escolhido.map { estilos[$0] } ?? "Sem seleção").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(escolhido == nil ? "Escolher":"Trocar").font(.caption.weight(.semibold)).foregroundStyle(aqua)
                        }.padding(10)
                    }.buttonStyle(.plain)
                    if p != .relogio { Divider().padding(.leading,72) }
                }
            }.background(papel,in:RoundedRectangle(cornerRadius:22))
            Button { somenteFavoritos = true } label: {
                Label("Meus favoritos",systemImage:"heart").padding(14).frame(maxWidth:.infinity,alignment:.leading).background(papel,in:RoundedRectangle(cornerRadius:16))
            }.foregroundStyle(tinta)
            Button { rota = .ajuda } label: {
                Label("Como usar o Lumi no iPhone",systemImage:"questionmark.circle").padding(14).frame(maxWidth:.infinity,alignment:.leading).background(papel,in:RoundedRectangle(cornerRadius:16))
            }.foregroundStyle(tinta)
            Text("Lumi 0.9 · versão de teste").font(.caption).foregroundStyle(.secondary)
        }
    }
    func escolha(_ p: PecaLumi) -> Int? {
        let a = combinacao.split(separator:",").compactMap { Int($0) }
        guard a.indices.contains(p.rawValue), estilos.indices.contains(a[p.rawValue]) else { return nil }
        return a[p.rawValue]
    }
}

struct DetalhePacote: View {
    let tema: Int
    @State var peca: PecaLumi
    @ObservedObject var sensor: SensorPainel
    @State private var editar = false
    @State private var editarPainel = false
    @State private var aviso = ""
    @State private var compartilhar = false
    @AppStorage("lumiFavoritos") private var favoritos = ""
    @AppStorage("lumiCombinacao") private var combinacao = "-1,-1,-1,-1"
    @Environment(\.dismiss) private var fechar
    init(tema:Int,peca:PecaLumi,sensor:SensorPainel) { self.tema = tema; self.sensor = sensor; _peca = State(initialValue:peca) }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:17) {
                    Text(Modelo.nomes[tema]).font(.system(size:32,weight:.bold)).tracking(-1.2).foregroundStyle(tinta)
                    ScrollView(.horizontal,showsIndicators:false) {
                        HStack(spacing:3) {
                            ForEach(PecaLumi.allCases) { p in ChipLumi(nome:p.curto,selecionado:peca == p) { peca = p } }
                        }
                    }
                    HStack { Spacer(); PreviewPeca(tema:tema,peca:peca).frame(maxWidth:peca == .painel ? 245 : 190); Spacer() }
                    Text(peca.nome).font(.title3.bold())
                    Text(descricao).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
                    if peca == .inicio || peca == .relogio {
                        BotaoLumi(titulo:"Personalizar widget",simbolo:"slider.horizontal.3") { editar = true }
                    } else if peca == .bloqueio {
                        BotaoLumi(titulo:"Salvar fundo para bloqueio",simbolo:"square.and.arrow.down") { compartilhar = true }
                        Text("Para o widget de bloqueio, mantenha a tela bloqueada pressionada, toque em Personalizar, depois em adicionar widgets e escolha Lumi.").font(.footnote).foregroundStyle(.secondary)
                    } else {
                        BotaoLumi(titulo:"Personalizar painel XL",simbolo:"slider.horizontal.3") { editarPainel = true }
                        Button("Como instalar na tela de início") {
                            aviso = "Pressione a tela de início, adicione um widget do Lumi · Painel de Controle, escolha o formato XL vertical (iOS 27) ou Grande. Depois pressione o widget e use Editar Widget para selecionar sua criação."
                        }.font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity).foregroundStyle(aqua)
                    }
                    Button { selecionar(todas:false) } label: {
                        HStack { Image(systemName:"plus.circle"); Text("Selecionar só esta peça"); Spacer(); Image(systemName:"chevron.right") }
                            .font(.subheadline.weight(.semibold)).padding(15).frame(maxWidth:.infinity)
                            .foregroundStyle(tinta).background(gelo,in:RoundedRectangle(cornerRadius:17))
                    }.buttonStyle(.plain)
                    Button { selecionar(todas:true) } label: {
                        Text("Usar pacote completo").font(.subheadline.weight(.semibold)).frame(maxWidth:.infinity).padding(11).foregroundStyle(aqua)
                    }.buttonStyle(.plain)
                    if peca != .bloqueio {
                        Button { compartilhar = true } label: { Label("Baixar papel de parede",systemImage:"square.and.arrow.down").font(.subheadline).frame(maxWidth:.infinity).padding(7) }
                            .foregroundStyle(aqua)
                    }
                }.padding(20)
            }.background(Color.white)
                .navigationTitle(estilos[tema]).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.topBarLeading) { Button("Fechar") { fechar() }.foregroundStyle(aqua) }
                    ToolbarItem(placement:.topBarTrailing) {
                        Button { alternarFavorito() } label: { Image(systemName:favoritos.split(separator:",").contains(Substring(String(tema))) ? "heart.fill":"heart").foregroundStyle(aqua) }.accessibilityLabel("Favoritar pacote")
                    }
                }
                .sheet(isPresented:$editar) { Editor(modelo:Modelo.tema(tema),id:nil) }
                .sheet(isPresented:$editarPainel) { EditorPainel(modelo:.preset(tema),id:nil,sensor:sensor) }
                .sheet(isPresented:$compartilhar) {
                    if let img = ArteLumi.imagem(tema,3) { CompartilharImagem(imagem:img) }
                }
                .alert("Lumi",isPresented:Binding(get:{!aviso.isEmpty},set:{if !$0 { aviso = "" }})) { Button("OK") { aviso = "" } } message:{ Text(aviso) }
        }
    }
    var descricao: String {
        switch peca {
        case .inicio: return "Prévia da composição. Personalize os widgets do Lumi e adicione-os pela galeria do iPhone. Ícones e fundo são configurados separadamente."
        case .bloqueio: return "Prévia estética. Baixe o fundo sem elementos e configure a tela bloqueada. Os widgets pequenos de relógio usam o estilo definido pelo iOS."
        case .painel: return "Um painel para a tela de início, em formato Extra Large Portrait (iOS 27) ou Grande. Personalize os módulos, atalhos, arte e indicadores com o editor dedicado. A Central de Controle original não é alterada."
        case .relogio: return "Relógio com a hora real. Personalize o fundo, fonte, detalhes e o tamanho, depois salve."
        }
    }
    func selecionar(todas: Bool) {
        var itens = combinacao.split(separator:",").compactMap { Int($0) }
        if itens.count != 4 { itens = [-1,-1,-1,-1] }
        if todas { itens = Array(repeating:tema,count:4) }
        else { itens[peca.rawValue] = tema }
        combinacao = itens.map(String.init).joined(separator:",")
        aviso = todas ? "Pacote salvo em Minha combinação. Configure cada peça no iPhone seguindo as instruções. O iOS não permite aplicar todas as telas automaticamente." : "Peça salva em Minha combinação."
    }
    func alternarFavorito() {
        var itens = favoritos.split(separator:",").compactMap { Int($0) }
        if itens.contains(tema) { itens.removeAll { $0 == tema } } else { itens.append(tema) }
        favoritos = itens.map(String.init).joined(separator:",")
    }
}

struct DetalheFundo: View {
    let tema: Int
    @Environment(\.dismiss) private var fechar
    @State private var compartilhar = false
    var body: some View {
        NavigationStack {
            VStack(spacing:15) {
                ArteView(tema:tema,faixa:3).aspectRatio(0.5,contentMode:.fit).frame(maxHeight:420)
                    .clipShape(RoundedRectangle(cornerRadius:25))
                Text("Salve a imagem e escolha-a em Ajustes → Imagem de Fundo.").font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                BotaoLumi(titulo:"Compartilhar ou salvar imagem",simbolo:"square.and.arrow.up") { compartilhar = true }
            }.padding(20).navigationTitle(Modelo.nomes[tema]).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.topBarLeading) { Button("Fechar") { fechar() }.foregroundStyle(aqua) } }
                .sheet(isPresented:$compartilhar) { if let img = ArteLumi.imagem(tema,3) { CompartilharImagem(imagem:img) } }
        }
    }
}
struct CompartilharImagem: UIViewControllerRepresentable {
    let imagem: UIImage
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems:[imagem],applicationActivities:nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController,context: Context) {}
}
struct GuiaLumi: View {
    @Environment(\.dismiss) private var fechar
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:20) {
                    Label("Tela de início",systemImage:"square.grid.2x2").font(.title3.bold())
                    Text("1. Salve uma criação no Lumi.\n2. Pressione a tela de início e toque em Adicionar Widget.\n3. Procure Lumi · Escolher widget.\n4. Adicione e, mantendo o widget pressionado, toque em Editar Widget para escolher a criação.")
                    Label("Painel de controle XL",systemImage:"rectangle.portrait").font(.title3.bold())
                    Text("1. Abra Widgets → Painéis XL e personalize o tema. Salve.\n2. Na tela de início, adicione Lumi · Painel de Controle e escolha XL vertical (iOS 27) ou Grande.\n3. Pressione o widget, escolha Editar Widget e selecione seu painel. Os indicadores são leituras do app; toque neles para atualizar.")
                    Label("Tela de bloqueio",systemImage:"lock").font(.title3.bold())
                    Text("Pressione a tela bloqueada, toque em Personalizar e escolha o widget do Lumi. O sistema controla a cor e o formato dos widgets pequenos.")
                    Label("Central de Controle",systemImage:"switch.2").font(.title3.bold())
                    Text("Pressione uma área vazia, toque em Adicionar um Controle e procure Lumi. Escolha Abrir tema do Lumi e configure o tema. O botão abre o editor do tema selecionado.")
                    Label("Versão de teste",systemImage:"info.circle").font(.title3.bold())
                    Text("O catálogo mostra composições de referência. Os widgets e o controle nativos são separados. Se uma criação ficar apenas no app, o perfil de assinatura não disponibilizou o grupo compartilhado.")
                }.padding(22).font(.subheadline).foregroundStyle(tinta)
            }.navigationTitle("Como instalar").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.topBarLeading) { Button("Fechar") { fechar() }.foregroundStyle(aqua) } }
        }
    }
}

struct Editor: View {
    @State private var modelo: Modelo
    @State private var registro: String
    @State private var importar = false
    @State private var aviso = ""
    @State private var foto: PhotosPickerItem?
    @State private var carregando = false
    @State private var salvo = false
    @Environment(\.dismiss) private var fechar

    init(modelo: Modelo,id: String?) {
        _modelo = State(initialValue:modelo)
        _registro = State(initialValue:id ?? UUID().uuidString)
        _salvo = State(initialValue:id != nil)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:19) {
                    HStack { Spacer(); AmostraLumi(modelo:modelo).frame(maxWidth:modelo.size == 0 ? 175 : 310); Spacer() }
                        .padding(.vertical,8)
                    VStack(alignment:.leading,spacing:12) {
                        Text("Tamanho").font(.headline)
                        Picker("Tamanho",selection:$modelo.size) {
                            ForEach(0..<3,id:\.self) { i in Text(tamanhosLumi[i]).tag(i) }
                        }.pickerStyle(.segmented)
                        TextField("Nome da criação",text:$modelo.name).textFieldStyle(.roundedBorder)
                        Button { importar = true } label: { Label("Importar criação do Safari",systemImage:"square.and.arrow.down") }.foregroundStyle(aqua)
                        Button("Reabrir versão salva neste tamanho") {
                            if let item = Compartilhado.ler(modelo.size) { modelo = item }
                            else { aviso = "Ainda não há uma versão antiga salva nesse tamanho." }
                        }.font(.subheadline).foregroundStyle(aqua)
                    }.padding(16).background(papel,in:RoundedRectangle(cornerRadius:21))
                    VStack(alignment:.leading,spacing:12) {
                        Text("Modelo").font(.headline)
                        ScrollView(.horizontal,showsIndicators:false) {
                            HStack(spacing:10) {
                                ForEach(Array(estilos.indices),id:\.self) { i in
                                    Button {
                                        let size = modelo.size
                                        modelo = Modelo.tema(i)
                                        modelo.size = size
                                        foto = nil
                                    } label: {
                                        VStack(spacing:5) {
                                            AmostraLumi(modelo:Modelo.tema(i)).frame(width:70)
                                                .overlay(RoundedRectangle(cornerRadius:22).stroke(modelo.bg == i ? aqua : .clear,lineWidth:2))
                                            Text(estilos[i]).font(.system(size:10)).lineLimit(1)
                                        }
                                    }.buttonStyle(.plain)
                                }
                            }.padding(3)
                        }
                        Text("Conteúdo").font(.headline)
                        Picker("Conteúdo",selection:$modelo.kind) {
                            Text("Livre").tag(0); Text("Relógio").tag(1); Text("Data").tag(2); Text("Calendário").tag(3)
                        }.pickerStyle(.segmented)
                        TextField("Sua frase",text:$modelo.text).textFieldStyle(.roundedBorder)
                        PhotosPicker(selection:$foto,matching:.images) { Label("Usar foto",systemImage:"photo") }.foregroundStyle(aqua)
                        HStack {
                            if modelo.bg == 5 { Button("Remover foto") { modelo.photo = ""; modelo.bg = -1; foto = nil } }
                            Button("Cor sólida") { modelo.bg = -1; modelo.photo = ""; foto = nil }
                        }.font(.caption).foregroundStyle(aqua)
                    }.padding(16).background(papel,in:RoundedRectangle(cornerRadius:21))
                    ajustes
                    if salvo {
                        Button("Salvar como nova criação") { registro = UUID().uuidString; salvar() }.font(.subheadline).foregroundStyle(aqua)
                    }
                }.padding(19)
            }.background(Color.white)
                .safeAreaInset(edge:.bottom) {
                    BotaoLumi(titulo:carregando ? "Preparando foto..." : "Salvar widget",simbolo:"checkmark") { salvar() }
                        .disabled(carregando).padding(.horizontal,20).padding(.vertical,8).background(.regularMaterial)
                }
                .navigationTitle("Editar widget").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.topBarLeading) { Button("Fechar") { fechar() }.foregroundStyle(aqua) } }
                .alert("Lumi",isPresented:Binding(get:{!aviso.isEmpty},set:{if !$0 { aviso = "" }})) { Button("OK") { aviso = "" } } message: { Text(aviso) }
                .fileImporter(isPresented:$importar,allowedContentTypes:[.json],onCompletion:importarArquivo)
                .task(id:foto) { await carregarFoto() }
        }
    }
    var ajustes: some View {
        VStack(alignment:.leading,spacing:13) {
            Text("Acabamento").font(.headline)
            Picker("Fonte",selection:$modelo.font) {
                Text("Moderna").tag(0); Text("Clássica").tag(1); Text("Mono").tag(2); Text("Redonda").tag(3)
            }.pickerStyle(.segmented)
            HStack {
                Text("Enfeite")
                Spacer()
                Picker("Enfeite",selection:$modelo.orn) {
                    ForEach(0..<8,id:\.self) { i in Text(i == 0 ? "Nenhum" : Modelo.enfeites[i]).tag(i) }
                }.tint(aqua)
            }
            Divider()
            ColorPicker("Texto",selection:cor(\.ink),supportsOpacity:false)
            ColorPicker("Fundo e vidro",selection:cor(\.shade),supportsOpacity:false)
            ColorPicker("Símbolo",selection:cor(\.accent),supportsOpacity:false)
            HStack { Text("Intensidade do vidro"); Spacer(); Text("\(modelo.glass)%").monospacedDigit().foregroundStyle(.secondary) }
            Slider(value:Binding(get:{Double(modelo.glass)},set:{ modelo.glass = Int($0) }),in:0...100,step:1).tint(aqua)
        }.padding(16).background(papel,in:RoundedRectangle(cornerRadius:21))
    }
    func cor(_ key: WritableKeyPath<Modelo,String>) -> Binding<Color> {
        Binding(get:{ Color(hex:modelo[keyPath:key]) },set:{ value in
            var r:CGFloat = 0, g:CGFloat = 0, b:CGFloat = 0, a:CGFloat = 0
            if UIColor(value).getRed(&r,green:&g,blue:&b,alpha:&a) {
                modelo[keyPath:key] = String(format:"#%02X%02X%02X",Int(max(0,min(1,r))*255),Int(max(0,min(1,g))*255),Int(max(0,min(1,b))*255))
            }
        })
    }
    func salvar() {
        modelo.name = modelo.name.trimmingCharacters(in:.whitespacesAndNewlines)
        if modelo.name.isEmpty { modelo.name = "Meu widget" }
        guard modelo.valido else { aviso = "Use até 48 caracteres na frase e 64 no nome."; return }
        do {
            let sincronizado = try BibliotecaLumi.salvar(modelo,id:registro)
            salvo = true
            WidgetCenter.shared.reloadAllTimelines()
            aviso = sincronizado ? "Salvo em Minhas criações! Na galeria, adicione Lumi · Escolher widget e depois selecione \(modelo.name) em Editar Widget." : "Sua criação foi salva no app, mas ainda não pôde ser compartilhada com os widgets. A assinatura de teste pode restringir App Groups."
        } catch { aviso = "Não foi possível salvar esta criação." }
    }
    func importarArquivo(_ result: Result<URL,Error>) {
        do {
            let url = try result.get()
            let acesso = url.startAccessingSecurityScopedResource()
            defer { if acesso { url.stopAccessingSecurityScopedResource() } }
            guard (try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0) < 3_000_000 else { aviso = "Arquivo muito grande."; return }
            let doc = try JSONDecoder().decode(Arquivo.self,from:Data(contentsOf:url))
            let x = doc.widget
            guard doc.version == 1, x.valido, x.bg != 5 || x.imagem() != nil else { aviso = "Criação incompatível."; return }
            modelo = x
        } catch { aviso = "Não consegui importar. Escolha um JSON exportado pelo Lumi." }
    }
    @MainActor func carregarFoto() async {
        guard let foto else { return }
        carregando = true
        defer { carregando = false }
        guard let bytes = try? await foto.loadTransferable(type:Data.self),let img = UIImage(data:bytes) else { aviso = "Não consegui abrir essa foto."; return }
        let scale = min(1,850/max(img.size.width,img.size.height))
        let size = CGSize(width:img.size.width*scale,height:img.size.height*scale)
        guard size.width > 0 && size.height > 0 else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size:size,format:format).image { _ in img.draw(in:CGRect(origin:.zero,size:size)) }
        if !Task.isCancelled, let jpeg = small.jpegData(compressionQuality:0.83) {
            modelo.photo = "data:image/jpeg;base64," + jpeg.base64EncodedString()
            modelo.bg = 5
        }
    }
}
