import SwiftUI
import UIKit
import WidgetKit
import PhotosUI
import CoreMotion
import Network

private let tintaPainel = Color(hex:"#19242D")
private let aquaPainel = Color(hex:"#007F88")
private let fundoEditor = Color(hex:"#F4F7FA")

// Only the app requests motion permission and reads brightness and network.
// The widget displays the last real observations, not invented live status.
final class SensorPainel: ObservableObject {
    @Published private(set) var dados = BibliotecaPainel.dados(BibliotecaLumi.local)
    @Published private(set) var permissao = CMPedometer.authorizationStatus()
    private let pedometro = CMPedometer()
    private let monitor = NWPathMonitor()
    private var monitorando = false
    private var ultimaGravacao = Date.distantPast

    func ativar() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        atualizar()
        if !monitorando {
            monitorando = true
            monitor.pathUpdateHandler = { [weak self] path in
                let rede: String
                if path.status != .satisfied { rede = "Sem conexão" }
                else if path.usesInterfaceType(.wifi) { rede = "Wi-Fi conectado" }
                else if path.usesInterfaceType(.cellular) { rede = "Rede celular" }
                else if path.usesInterfaceType(.wiredEthernet) { rede = "Ethernet" }
                else { rede = "Rede conectada" }
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.dados.rede = rede
                    self.dados.atualizado = Date()
                    self.persistir()
                }
            }
            monitor.start(queue:DispatchQueue(label:"lumi.painel.rede"))
        }
    }
    func tela() -> UIScreen? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first(where:{ $0.activationState == .foregroundActive })?.screen
    }
    func atualizar() {
        let d = UIDevice.current
        dados.atualizado = Date()
        dados.bateria = d.batteryLevel < 0 ? nil : Int((d.batteryLevel*100).rounded())
        dados.brilho = tela().map { Int(($0.brightness*100).rounded()) }
        dados.modelo = d.model
        dados.sistema = "iOS " + d.systemVersion
        if CMPedometer.authorizationStatus() == .authorized {
            consultarPassos()
        } else {
            permissao = CMPedometer.authorizationStatus()
            dados.passos = nil
            dados.dataPassos = nil
        }
        persistir()
    }
    func brilho(_ valor: Double) {
        guard let tela = tela() else { return }
        tela.brightness = CGFloat(max(0,min(1,valor)))
        dados.brilho = Int((tela.brightness*100).rounded())
        dados.atualizado = Date()
        if Date().timeIntervalSince(ultimaGravacao) > 1 { persistir() }
    }
    func solicitarOuConsultarPassos() {
        if CMPedometer.authorizationStatus() == .denied {
            if let url = URL(string:UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        } else { consultarPassos() }
    }
    var tituloPassos: String {
        switch permissao {
        case .authorized: return "Atualizar passos"
        case .denied: return "Abrir ajustes de permissão"
        case .restricted: return "Acesso a Movimento restrito"
        default: return "Permitir acesso a Movimento"
        }
    }
    func consultarPassos() {
        guard CMPedometer.isStepCountingAvailable() else {
            dados.passos = nil; dados.dataPassos = nil; persistir(); return
        }
        let agora = Date()
        let inicio = Calendar.current.startOfDay(for:agora)
        pedometro.queryPedometerData(from:inicio,to:agora) { [weak self] resultado,erro in
            DispatchQueue.main.async {
                guard let self else { return }
                self.permissao = CMPedometer.authorizationStatus()
                if erro == nil, let resultado {
                    self.dados.passos = resultado.numberOfSteps.intValue
                    self.dados.dataPassos = agora
                } else {
                    self.dados.passos = nil; self.dados.dataPassos = nil
                }
                self.persistir()
            }
        }
    }
    func persistir() {
        ultimaGravacao = Date()
        BibliotecaPainel.salvarDados(dados)
        WidgetCenter.shared.reloadTimelines(ofKind:"LumiPainelPortrait")
    }
    deinit { monitor.cancel() }
}

enum DestinoPainel: Identifiable {
    case editar(ModeloPainel,String?)
    case dados(ModeloPainel,String)
    var id: String {
        switch self {
        case .editar(_,let id): return "painel-editor-\(id ?? "novo")"
        case .dados(_,let acao): return "painel-dados-\(acao)"
        }
    }
}

struct AmostraPainel: View {
    let m: ModeloPainel
    var dados: DadosPainel = DadosPainel()
    var body: some View {
        TimelineView(.everyMinute) { t in
            PainelVisual(modelo:m,dados:dados,data:t.date,id:"painel-\(m.tema)")
                .background { FundoPainel(modelo:m) }
        }.aspectRatio(0.64,contentMode:.fit)
            .clipShape(RoundedRectangle(cornerRadius:23))
            .overlay(RoundedRectangle(cornerRadius:23).strokeBorder(.white.opacity(0.55),lineWidth:1))
    }
}

struct EditorPainel: View {
    @Environment(\.dismiss) private var fechar
    @ObservedObject var sensor: SensorPainel
    @State private var m: ModeloPainel
    @State private var original: ModeloPainel
    @State private var registro: String
    @State private var categoria = "Estilo"
    @State private var selecionado: Int?
    @State private var adesivo: UUID?
    @State private var fotoArte: PhotosPickerItem?
    @State private var fotoFundo: PhotosPickerItem?
    @State private var fotoAdesivo: PhotosPickerItem?
    @State private var aviso = ""
    @State private var confirmarSaida = false
    @State private var confirmarRestaurar = false
    @State private var ampliar = false
    let categorias = ["Estilo","Atalhos","Módulos","Imagens","Adesivos","Fundo","Texto","Música"]
    init(modelo:ModeloPainel,id:String?,sensor:SensorPainel) {
        _m = State(initialValue:modelo)
        _original = State(initialValue:modelo)
        _registro = State(initialValue:id ?? UUID().uuidString)
        self.sensor = sensor
    }
    var body: some View {
        NavigationStack {
            VStack(spacing:0) {
                HStack(alignment:.center,spacing:12) {
                    VStack(alignment:.leading,spacing:3) {
                        Text(Modelo.nomes[m.tema]).font(.system(size:22,weight:.bold)).foregroundStyle(tintaPainel)
                        Text("Extra Large Portrait · Tela de início").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { ampliar = true } label: {
                        Image(systemName:"arrow.up.left.and.arrow.down.right").font(.system(size:17,weight:.semibold))
                            .padding(11).background(.white,in:Circle()).foregroundStyle(aquaPainel)
                    }.accessibilityLabel("Ampliar prévia")
                }.padding(.horizontal,18).padding(.top,10)
                previa.frame(height:310).padding(.vertical,9)
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:7) {
                        ForEach(categorias,id:\.self) { cat in
                            ChipLumi(nome:cat,selecionado:categoria == cat) { categoria = cat }
                        }
                    }.padding(.horizontal,15)
                }.padding(.bottom,9)
                Divider()
                ScrollView {
                    VStack(alignment:.leading,spacing:14) {
                        switch categoria {
                        case "Estilo": estilo
                        case "Atalhos": atalhos
                        case "Módulos": modulos
                        case "Imagens": imagens
                        case "Adesivos": stickers
                        case "Fundo": fundos
                        case "Texto": texto
                        default: musica
                        }
                    }.padding(16).padding(.bottom,8)
                }.background(.white)
                BotaoLumi(titulo:"Salvar painel",simbolo:"checkmark") { salvar() }
                    .padding(.horizontal,18).padding(.vertical,9)
                    .background(.white)
            }.background(fundoEditor)
                .navigationTitle("Editor do painel").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.topBarLeading) { Button("Fechar") { if m != original { confirmarSaida = true } else { fechar() } }.foregroundStyle(aquaPainel) }
                    ToolbarItem(placement:.topBarTrailing) {
                        Menu {
                            Button("Salvar como cópia",systemImage:"plus.square.on.square") {
                                registro = UUID().uuidString
                                m.nome = String((m.nome + " · cópia").prefix(64)); salvar()
                            }
                            Button("Restaurar tema",systemImage:"arrow.counterclockwise",role:.destructive) { confirmarRestaurar = true }
                        } label: { Image(systemName:"ellipsis.circle").foregroundStyle(aquaPainel) }
                    }
                }
                .interactiveDismissDisabled(m != original)
                .alert("Lumi",isPresented:Binding(get:{!aviso.isEmpty},set:{if !$0 { aviso = "" }})) {
                    Button("OK") { aviso = "" }
                } message:{ Text(aviso) }
                .confirmationDialog("Descartar alterações?",isPresented:$confirmarSaida,titleVisibility:.visible) {
                    Button("Descartar",role:.destructive) { fechar() }
                    Button("Cancelar",role:.cancel) {}
                }
                .confirmationDialog("Restaurar aparência e configurações originais?",isPresented:$confirmarRestaurar,titleVisibility:.visible) {
                    Button("Restaurar",role:.destructive) { m = .preset(m.tema); adesivo = nil }
                    Button("Cancelar",role:.cancel) {}
                }
                .sheet(isPresented:$ampliar) {
                    NavigationStack {
                        AmostraPainel(m:m,dados:sensor.dados).padding(20).frame(maxWidth:.infinity,maxHeight:.infinity)
                            .background(fundoEditor).navigationTitle("Prévia do painel")
                            .toolbar { ToolbarItem(placement:.topBarTrailing) { Button("OK") { ampliar = false } } }
                    }
                }
                .sheet(item:Binding(get:{selecionado.map { EscolhaSlot(id:$0) }},set:{selecionado = $0?.id})) { escolha in
                    EscolherAtalho(atual:m.atalhos[escolha.id]) { a in m.atalhos[escolha.id] = a; selecionado = nil }
                }
        }.task { sensor.ativar() }
            .task(id:fotoArte) { if let item = fotoArte { await importar(item,tipo:"arte") } }
            .task(id:fotoFundo) { if let item = fotoFundo { await importar(item,tipo:"fundo") } }
            .task(id:fotoAdesivo) { if let item = fotoAdesivo { await importar(item,tipo:"adesivo") } }
    }
    var previa: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = max(1,min(geo.size.width-32,h*0.64))
            ZStack {
                if m.fundo == "sem" {
                    Color(hex:"#D5E2E5")
                }
                TimelineView(.everyMinute) { t in
                    PainelVisual(modelo:m,dados:sensor.dados,data:t.date,id:registro,selecionar:{ acao,slot in
                        switch acao {
                        case "atalho": categoria = "Atalhos"; selecionado = slot
                        case "arte": categoria = "Imagens"
                        case "musica": categoria = "Música"
                        default: categoria = "Módulos"
                        }
                    },mostrarAdesivos:false)
                    .background { FundoPainel(modelo:m) }
                }
                ForEach(m.adesivos) { sticker in
                    DesenhoAdesivo(sticker:sticker,cor:m.brilho)
                        .rotationEffect(.degrees(sticker.giro))
                        .frame(width:w*sticker.escala,height:w*sticker.escala)
                        .overlay {
                            if adesivo == sticker.id && categoria == "Adesivos" {
                                RoundedRectangle(cornerRadius:5).strokeBorder(.white,style:StrokeStyle(lineWidth:1,dash:[4,3]))
                            }
                        }
                        .position(x:w*sticker.x,y:h*sticker.y)
                        .onTapGesture { categoria = "Adesivos"; adesivo = sticker.id }
                        .gesture(DragGesture(coordinateSpace:.named("previa")).onChanged { v in
                            guard let i = m.adesivos.firstIndex(where:{$0.id == sticker.id}) else { return }
                            adesivo = sticker.id; categoria = "Adesivos"
                            m.adesivos[i].x = Double(min(max(v.location.x/w,0.04),0.96))
                            m.adesivos[i].y = Double(min(max(v.location.y/h,0.04),0.96))
                        })
                }
            }.frame(width:w,height:h)
                .coordinateSpace(name:"previa")
                .clipShape(RoundedRectangle(cornerRadius:25))
                .overlay(RoundedRectangle(cornerRadius:25).strokeBorder(.white.opacity(0.72),lineWidth:1))
                .shadow(color:.black.opacity(0.15),radius:9,y:4)
                .frame(maxWidth:.infinity,maxHeight:.infinity)
        }
    }
    var estilo: some View {
        VStack(alignment:.leading,spacing:14) {
            TextField("Nome da criação",text:$m.nome).textFieldStyle(.roundedBorder)
            HStack(spacing:11) {
                ForEach(0..<3,id:\.self) { i in
                    let exemplo = variante(i)
                    Button { m.variante = i } label: {
                        VStack(spacing:5) {
                            ZStack {
                                LinearGradient(colors:[exemplo.corPrincipal,exemplo.corProfunda,exemplo.brilho],startPoint:.topLeading,endPoint:.bottomTrailing)
                                if let img = ImagensPainel.arte(m.tema,"arte") {
                                    Image(uiImage:img).resizable().scaledToFit().opacity(0.58)
                                }
                            }.frame(height:57).clipShape(RoundedRectangle(cornerRadius:13))
                                .overlay(RoundedRectangle(cornerRadius:13).strokeBorder(m.variante == i ? aquaPainel : .clear,lineWidth:3))
                            Text(["Original","Suave","Intenso"][i]).font(.caption.weight(.medium)).foregroundStyle(tintaPainel)
                        }
                    }.buttonStyle(.plain)
                }
            }
            controle("Intensidade do vidro",valor:$m.vidro)
        }
    }
    func variante(_ i:Int) -> ModeloPainel { var item = m; item.variante = i; return item }
    var atalhos: some View {
        VStack(alignment:.leading,spacing:7) {
            Text("Toque em um ícone da prévia ou escolha abaixo.").font(.footnote).foregroundStyle(.secondary)
            ForEach(0..<6,id:\.self) { i in
                Button { selecionado = i } label: {
                    HStack(spacing:12) {
                        Image(systemName:m.atalhos[i].simbolo).font(.system(size:19,weight:.semibold))
                            .frame(width:39,height:39).background(fundoEditor,in:RoundedRectangle(cornerRadius:12))
                        Text(m.atalhos[i].vazia ? "Adicionar atalho" : m.atalhos[i].nome).font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName:"chevron.right").font(.caption).foregroundStyle(.secondary)
                    }.foregroundStyle(tintaPainel)
                }.buttonStyle(.plain)
                if i != 5 { Divider() }
            }
        }
    }
    var modulos: some View {
        VStack(alignment:.leading,spacing:12) {
            Toggle("Indicador de passos",isOn:$m.mostrarPassos)
            if m.mostrarPassos {
                Stepper(value:$m.meta,in:500...50000,step:500) { Text("Meta: \(m.meta.formatted()) passos") }
                if sensor.permissao == .restricted {
                    Text(sensor.tituloPassos).font(.caption).foregroundStyle(.secondary)
                } else {
                    Button { sensor.solicitarOuConsultarPassos() } label: { Label(sensor.tituloPassos,systemImage:"figure.walk") }.font(.subheadline)
                }
                Text("Leitura do pedômetro do iPhone. Acesso opcional; sem permissão exibimos —.").font(.caption).foregroundStyle(.secondary)
            }
            Toggle("Indicador de brilho",isOn:$m.mostrarBrilho)
            Toggle("Estado da conexão",isOn:$m.mostrarRede)
            Picker("Módulo lateral",selection:$m.moduloArte) {
                Text("Arte ou foto").tag("arte"); Text("Relógio").tag("relogio")
                Text("Calendário").tag("calendario"); Text("Ocultar").tag("sem")
            }
            Picker("Módulo inferior",selection:$m.moduloBase) {
                Text("Música").tag("musica"); Text("Relógio").tag("relogio")
                Text("Calendário").tag("calendario"); Text("Frase").tag("frase"); Text("Ocultar").tag("sem")
            }
            if m.moduloBase == "frase" { TextField("Sua frase",text:$m.frase).textFieldStyle(.roundedBorder) }
            Text("Bateria, brilho e rede exibem a última leitura do Lumi, com horário. Toque no widget para abrir os dados e atualizá-los.").font(.caption).foregroundStyle(.secondary)
        }.tint(aquaPainel)
    }
    var imagens: some View {
        VStack(alignment:.leading,spacing:13) {
            if m.moduloArte != "arte" { Button("Usar módulo de imagem") { m.moduloArte = "arte" }.foregroundStyle(aquaPainel) }
            HStack(spacing:13) {
                if let img = m.fotoArte.flatMap({UIImage(data:$0)}) ?? ImagensPainel.arte(m.tema,"arte") {
                    Image(uiImage:img).resizable().scaledToFill().frame(width:85,height:85).clipped().clipShape(RoundedRectangle(cornerRadius:15))
                }
                VStack(alignment:.leading,spacing:8) {
                    PhotosPicker(selection:$fotoArte,matching:.images) { Label("Escolher foto",systemImage:"photo") }.foregroundStyle(aquaPainel)
                    Button("Restaurar arte do tema") { m.fotoArte = nil; m.moduloArte = "arte" }
                        .font(.subheadline).foregroundStyle(tintaPainel)
                }
                Spacer()
            }
            Text("O módulo é decorativo, sem atalho próprio para música ou outros aplicativos. O iOS pode abrir o Lumi ao tocar em áreas sem atalho.").font(.footnote).foregroundStyle(.secondary)
        }
    }
    var stickers: some View {
        VStack(alignment:.leading,spacing:10) {
            Text("Adicione até 8 adesivos e arraste na prévia.").font(.footnote).foregroundStyle(.secondary)
            let itens = ["✦","✧","♡","🌹","🦋","🌸","🎀","✨","⭐","🌙","💎","🍒","🐚","☀️","🪩","🎞️","🫧","💿"]
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:6),spacing:8) {
                ForEach(itens,id:\.self) { s in
                    Button { adicionar(AdesivoPainel(simbolo:s)) } label: {
                        Text(s).font(.system(size:27)).frame(height:43).frame(maxWidth:.infinity).background(fundoEditor,in:RoundedRectangle(cornerRadius:9))
                    }.buttonStyle(.plain).disabled(m.adesivos.count >= 8)
                }
            }
            PhotosPicker(selection:$fotoAdesivo,matching:.images) { Label("Importar imagem como adesivo",systemImage:"photo.badge.plus") }
                .foregroundStyle(aquaPainel).disabled(m.adesivos.count >= 8)
            if !m.adesivos.isEmpty {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack {
                        ForEach(m.adesivos) { a in
                            Button { adesivo = a.id } label: {
                                DesenhoAdesivo(sticker:a,cor:m.brilho).frame(width:38,height:38)
                                    .background(fundoEditor,in:RoundedRectangle(cornerRadius:9))
                                    .overlay(RoundedRectangle(cornerRadius:9).strokeBorder(adesivo == a.id ? aquaPainel : .clear,lineWidth:2))
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
            if let i = m.adesivos.firstIndex(where:{$0.id == adesivo}) {
                Text("Tamanho").font(.caption.weight(.semibold))
                Slider(value:$m.adesivos[i].escala,in:0.06...0.32)
                Text("Rotação").font(.caption.weight(.semibold))
                Slider(value:$m.adesivos[i].giro,in:-180...180)
                Button(role:.destructive) { m.adesivos.removeAll { $0.id == adesivo }; adesivo = nil } label: { Label("Excluir adesivo",systemImage:"trash") }
            }
        }.tint(aquaPainel)
    }
    var fundos: some View {
        VStack(alignment:.leading,spacing:12) {
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:4) {
                    ForEach(["tema","cor","degrade","sem"],id:\.self) { id in
                        let nomes = ["tema":"Tema","cor":"Cor","degrade":"Degradê","sem":"Sem fundo"]
                        ChipLumi(nome:nomes[id] ?? id,selecionado:m.fundo == id) { m.fundo = id }
                    }
                }
            }
            PhotosPicker(selection:$fotoFundo,matching:.images) { Label(m.fundo == "foto" ? "Trocar foto de fundo" : "Usar minha foto",systemImage:"photo") }
                .foregroundStyle(aquaPainel)
            if m.fundo == "cor" || m.fundo == "degrade" {
                ColorPicker("Cor do fundo",selection:cor(\.corFundo),supportsOpacity:false)
            }
            if m.fundo != "sem" { controle("Opacidade da camada",valor:$m.opacidade) }
            else { Text("Remove o fundo do Lumi. A aparência final depende da renderização do iOS; não promete transparência real do papel de parede.").font(.caption).foregroundStyle(.secondary) }
        }
    }
    var texto: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack(spacing:7) {
                ForEach(0..<4,id:\.self) { i in
                    Button { m.fonte = i } label: {
                        VStack(spacing:5) {
                            Text("Aa").font(.system(size:25,design:[.default,.serif,.monospaced,.rounded][i]))
                            Text(["Sistema","Clássica","Mono","Redonda"][i]).font(.caption2)
                        }.frame(maxWidth:.infinity).padding(.vertical,9)
                            .background(m.fonte == i ? Color(hex:"#E5F6F7") : fundoEditor,in:RoundedRectangle(cornerRadius:12))
                            .foregroundStyle(tintaPainel)
                    }.buttonStyle(.plain)
                }
            }
            ColorPicker("Cor dos textos e ícones",selection:cor(\.corTexto),supportsOpacity:false)
        }
    }
    var musica: some View {
        VStack(alignment:.leading,spacing:12) {
            if m.moduloBase != "musica" { Button("Adicionar módulo de música") { m.moduloBase = "musica" }.foregroundStyle(aquaPainel) }
            Picker("Serviço",selection:$m.musica) {
                Text("Spotify").tag("spotify")
                Text("Apple Music").tag("music")
                Text("YouTube").tag("youtube")
            }.pickerStyle(.inline).tint(aquaPainel)
            Text("O cartão abre o serviço escolhido. Não há botões de reprodução simulados; os controles reais continuam no aplicativo de música.").font(.footnote).foregroundStyle(.secondary)
        }
    }
    func controle(_ titulo:String,valor:Binding<Int>) -> some View {
        VStack(spacing:7) {
            HStack { Text(titulo); Spacer(); Text("\(valor.wrappedValue)%").monospacedDigit().foregroundStyle(.secondary) }.font(.subheadline)
            Slider(value:Binding(get:{Double(valor.wrappedValue)},set:{valor.wrappedValue = Int($0)}),in:0...100,step:1).tint(aquaPainel)
        }
    }
    func cor(_ key: WritableKeyPath<ModeloPainel,String>) -> Binding<Color> {
        Binding(get:{Color(hex:m[keyPath:key])},set:{ value in
            var r:CGFloat = 0,g:CGFloat = 0,b:CGFloat = 0,a:CGFloat = 0
            if UIColor(value).getRed(&r,green:&g,blue:&b,alpha:&a) {
                m[keyPath:key] = String(format:"#%02X%02X%02X",Int(max(0,min(1,r))*255),Int(max(0,min(1,g))*255),Int(max(0,min(1,b))*255))
            }
        })
    }
    func adicionar(_ a:AdesivoPainel) { guard m.adesivos.count < 8 else { return }; m.adesivos.append(a); adesivo = a.id }
    func salvar() {
        m.nome = String(m.nome.trimmingCharacters(in:.whitespacesAndNewlines).prefix(64))
        if m.nome.isEmpty { m.nome = ModeloPainel.preset(m.tema).nome }
        guard m.valido else { aviso = "Confira o nome, a frase (até 80 caracteres) e as imagens."; return }
        do {
            let sync = try BibliotecaPainel.salvar(m,id:registro)
            original = m
            WidgetCenter.shared.reloadTimelines(ofKind:"LumiPainelPortrait")
            aviso = sync ? "Salvo em Perfil → Meus painéis. Na tela de início, adicione Lumi · Painel de Controle, escolha o tamanho vertical e selecione \(m.nome) em Editar Widget." : "Salvo no Lumi. O grupo de apps da assinatura não permitiu sincronizar com o widget. Os painéis padrão continuam disponíveis; criações locais não aparecem na galeria até resolver a assinatura."
        } catch { aviso = "Não foi possível salvar o painel." }
    }
    @MainActor func importar(_ item:PhotosPickerItem,tipo:String) async {
        guard let bytes = try? await item.loadTransferable(type:Data.self),let img = UIImage(data:bytes),
              img.size.width > 0,img.size.height > 0 else { aviso = "Não consegui abrir a imagem."; return }
        let limite: CGFloat = tipo == "adesivo" ? 260 : 700
        let fator = min(1,limite/max(img.size.width,img.size.height))
        let size = CGSize(width:max(1,img.size.width*fator),height:max(1,img.size.height*fator))
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        let pequena = UIGraphicsImageRenderer(size:size,format:fmt).image { _ in img.draw(in:CGRect(origin:.zero,size:size)) }
        guard !Task.isCancelled else { return }
        if tipo == "adesivo" {
            guard let data = pequena.pngData(),data.count <= 240_000 else { aviso = "Use uma imagem menor para o adesivo."; return }
            var a = AdesivoPainel(); a.foto = data; adicionar(a); fotoAdesivo = nil
        } else {
            guard let data = pequena.jpegData(compressionQuality:0.82),data.count <= 550_000 else { aviso = "Use uma imagem menor."; return }
            if tipo == "arte" { m.fotoArte = data; m.moduloArte = "arte"; fotoArte = nil }
            else { m.fotoFundo = data; m.fundo = "foto"; fotoFundo = nil }
        }
    }
}

private struct EscolhaSlot: Identifiable { let id: Int }
private struct EscolherAtalho: View {
    let atual: AtalhoPainel
    let escolher: (AtalhoPainel) -> Void
    @Environment(\.dismiss) private var fechar
    @State private var busca = ""
    @State private var site = ""
    @State private var titulo = ""
    @State private var selecao: AtalhoPainel
    @State private var forma: String
    @State private var corPersonalizada: Bool
    @State private var corIcone: Color
    init(atual:AtalhoPainel,escolher:@escaping (AtalhoPainel)->Void) {
        self.atual = atual; self.escolher = escolher
        _selecao = State(initialValue:atual)
        _forma = State(initialValue:atual.forma ?? "tema")
        _corPersonalizada = State(initialValue:atual.cor != nil)
        _corIcone = State(initialValue:atual.cor.map { Color(hex:$0) } ?? .white)
    }
    var destino: AtalhoPainel {
        let trim = site.trimmingCharacters(in:.whitespacesAndNewlines)
        let url = trim.contains("://") ? trim : "https://" + trim
        return AtalhoPainel(app:"site",titulo:String(titulo.prefix(28)),site:url)
    }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(role:.destructive) { selecao = AtalhoPainel(app:"vazio") } label: { Label("Remover atalho",systemImage:"minus.circle") }
                    LabeledContent("Escolhido",value:selecao.nome)
                    if !selecao.vazia {
                        Picker("Forma",selection:$forma) {
                            Text("Do tema").tag("tema"); Text("Pílula").tag("pill"); Text("Quadrada").tag("square")
                        }
                        Toggle("Cor personalizada do ícone",isOn:$corPersonalizada)
                        if corPersonalizada { ColorPicker("Cor",selection:$corIcone,supportsOpacity:false) }
                    }
                }
                Section("Aplicativos") {
                    ForEach(DadosAtalho.todos.filter { busca.isEmpty || $0.nome.localizedCaseInsensitiveContains(busca) }) { item in
                        Button { selecao = AtalhoPainel(app:item.id) } label: {
                            HStack {
                                Image(systemName:item.simbolo).frame(width:31)
                                Text(item.nome); Spacer()
                                if selecao.app == item.id { Image(systemName:"checkmark").foregroundStyle(aquaPainel) }
                            }.foregroundStyle(tintaPainel)
                        }
                    }
                }
                Section("Site personalizado") {
                    TextField("Nome",text:$titulo)
                    TextField("https://exemplo.com",text:$site).keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("Selecionar site") { selecao = destino }.disabled(!destino.valido || site.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                }
            }.tint(aquaPainel).searchable(text:$busca,prompt:"Buscar aplicativos")
                .navigationTitle("Escolher atalho").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.topBarLeading) { Button("Cancelar") { fechar() } }
                    ToolbarItem(placement:.topBarTrailing) { Button("Aplicar") { aplicar() }.fontWeight(.semibold) }
                }
                .onAppear { if atual.app == "site" { site = atual.site; titulo = atual.titulo } }
        }
    }
    func aplicar() {
        var a = selecao
        a.forma = forma
        if corPersonalizada {
            var r:CGFloat = 0,g:CGFloat = 0,b:CGFloat = 0,alpha:CGFloat = 0
            if UIColor(corIcone).getRed(&r,green:&g,blue:&b,alpha:&alpha) {
                a.cor = String(format:"#%02X%02X%02X",Int(max(0,min(1,r))*255),Int(max(0,min(1,g))*255),Int(max(0,min(1,b))*255))
            }
        } else { a.cor = nil }
        escolher(a); fechar()
    }
}
struct TelaDadosPainel: View {
    let modelo:ModeloPainel
    let acao:String
    @ObservedObject var sensor:SensorPainel
    @Environment(\.dismiss) private var fechar
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            List {
                Section("Informações do iPhone") {
                    LabeledContent("Dispositivo",value:sensor.dados.modelo ?? "—")
                    LabeledContent("Sistema",value:sensor.dados.sistema ?? "—")
                    LabeledContent("Bateria",value:sensor.dados.bateria.map { "\($0)%" } ?? "—")
                    LabeledContent("Conexão atual",value:sensor.dados.rede ?? "—")
                    Button("Atualizar leituras",systemImage:"arrow.clockwise") { sensor.atualizar() }
                }.id("dados")
                Section("Brilho") {
                    if let b = sensor.dados.brilho {
                        Slider(value:Binding(get:{Double(sensor.dados.brilho ?? b)/100},set:{sensor.brilho($0)}),in:0...1,onEditingChanged:{ ativo in if !ativo { sensor.persistir() } })
                        Text("\(sensor.dados.brilho ?? b)%").monospacedDigit()
                    } else { Text("Brilho indisponível") }
                }.id("brilho")
                Section("Passos de hoje") {
                    LabeledContent("Passos",value:sensor.dados.passosHoje(Date()).map { $0.formatted() } ?? "—")
                    LabeledContent("Meta deste painel",value:modelo.meta.formatted())
                    if sensor.permissao == .restricted { Text(sensor.tituloPassos).foregroundStyle(.secondary) }
                    else { Button(sensor.tituloPassos) { sensor.solicitarOuConsultarPassos() } }
                    Text("Sem acesso a Movimento, o valor não será exibido. Pode mudar a permissão em Ajustes → Privacidade e Segurança → Movimento e Preparo Físico.").font(.caption).foregroundStyle(.secondary)
                }.id("passos")
                Section {
                    Text("Os indicadores mostram a última consulta. Wi-Fi, Bluetooth e rede móvel continuam sendo administrados pelo iOS.").font(.footnote).foregroundStyle(.secondary)
                }
            }.tint(aquaPainel)
                .onAppear { DispatchQueue.main.async { proxy.scrollTo(acao,anchor:.top) } }
            }.navigationTitle(acao == "brilho" ? "Brilho" : (acao == "passos" ? "Passos" : "Dados do painel")).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement:.topBarTrailing) { Button("Fechar") { fechar() } } }
        }.task { sensor.ativar() }
    }
}
