// Ajouter un aliment (modale .sheet, depuis le menu « + ») : onglets en puces Rechercher / Mes aliments, aliments sélectionnés ; la quantité et le repas arrivent avec F14.

import SwiftUI

struct AddFoodScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AddFoodViewModel
    @FocusState private var isSearchFocused: Bool
    
    init(foodService: any FoodServicing) {
        
        _viewModel = State(initialValue: AddFoodViewModel(service: foodService))
        
    }
    
    var body: some View {
        
        NavigationStack {
            
            ScrollView(.vertical, showsIndicators: false) {
                
                VStack(alignment: .leading, spacing: Styles.spacing) {
                    
                    // Onglets Rechercher / Mes aliments : puces du design system (maquettes)
                    HStack(spacing: Styles.chipSpacing) {
                        
                        ForEach(AddFoodViewModel.Tab.allCases) { tab in
                            
                            Chip(title: tab.title, icon: tab.icon, isSelected: viewModel.tab == tab) { viewModel.tab = tab }
                            
                        }
                        
                    }
                    
                    searchBar
                    
                    selectionTray
                    
                    results
                    
                }
                .padding(.horizontal, Styles.padding)
                .padding(.bottom, Styles.padding)
                
            }
            .scrollDismissesKeyboard(.interactively)
            .background { Styles.background.ignoresSafeArea() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                
                ToolbarItem(placement: .topBarLeading) {
                    
                    Text("Ajouter un aliment")
                        .zakfitFont(Styles.titleFont)
                        .foregroundStyle(Styles.titleColor)
                        .fixedSize()
                        .accessibilityAddTraits(.isHeader)
                    
                }
                .sharedBackgroundVisibility(.hidden)
                
                // Fermeture native (croix système, verre d'iOS 26)
                ToolbarItem(placement: .topBarTrailing) {
                    
                    Button(role: .close) { dismiss() }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        .onChange(of: viewModel.searchText) { _, _ in viewModel.scheduleSearch() }
        .onChange(of: viewModel.tab) { _, _ in viewModel.tabChanged() }
        
    }
    
    // Barre de recherche, avec « Annuler » orange pendant la saisie
    private var searchBar: some View {
        
        HStack(spacing: Styles.innerSpacing) {
            
            HStack(spacing: Styles.innerSpacing) {
                
                AppImage.Icon.search.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: Styles.iconSize, height: Styles.iconSize)
                    .foregroundStyle(Styles.secondaryColor)
                    .accessibilityHidden(true)
                
                TextField("Rechercher un aliment", text: $viewModel.searchText)
                    .zakfitFont(Styles.valueFont)
                    .autocorrectionDisabled()
                    .focused($isSearchFocused)
                    .submitLabel(.search)
                    .accessibilityLabel("Rechercher un aliment")
                
                // Effacer la saisie (maquettes : croix ronde dans le champ)
                if !viewModel.searchText.isEmpty {
                    
                    Button { viewModel.searchText = "" } label: {
                        
                        AppImage.Icon.close.image
                            .resizable()
                            .scaledToFit()
                            .frame(width: Styles.clearIconSize, height: Styles.clearIconSize)
                            .foregroundStyle(Styles.titleColor)
                            .frame(width: Styles.iconSize, height: Styles.iconSize)
                            .background(Styles.clearFill, in: Circle())
                        
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Effacer la recherche")
                    
                }
                
            }
            .padding(.horizontal, Styles.fieldPadding)
            .frame(minHeight: Styles.fieldHeight)
            .background(Styles.fieldFill, in: RoundedRectangle(cornerRadius: Styles.fieldRadius))
            .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(Styles.fieldBorder, lineWidth: AppToken.Border.thin))
            
            if isSearchFocused || !viewModel.searchText.isEmpty {
                
                Button("Annuler") {
                    
                    isSearchFocused = false
                    viewModel.cancelSearch()
                    
                }
                .zakfitFont(Styles.valueFont)
                .foregroundStyle(Styles.cancelColor)
                
            }
            
        }
        .animation(.easeOut(duration: Styles.animationDuration), value: isSearchFocused)
        
    }
    
    // Cadre en pointillés des aliments sélectionnés : vide ici ; F14 le remplit (quantité, repas, total des kcal)
    private var selectionTray: some View {
        
        Text("Aucun aliment sélectionné")
            .zakfitFont(Styles.trayFont)
            .foregroundStyle(Styles.secondaryColor)
            .frame(maxWidth: .infinity, minHeight: Styles.fieldHeight)
            .overlay(RoundedRectangle(cornerRadius: Styles.fieldRadius).stroke(Styles.fieldBorder, style: StrokeStyle(lineWidth: AppToken.Border.thin, dash: [Styles.dash, Styles.dashGap])))
        
    }
    
    // Liste selon l'état : invitation, chargement, erreur, vide, résultats
    @ViewBuilder
    private var results: some View {
        
        if viewModel.needsMoreLetters {
            
            Text("Tape au moins 2 lettres pour chercher un aliment.")
                .zakfitFont(Styles.noteFont)
                .foregroundStyle(Styles.secondaryColor)
            
        } else {
            
            switch viewModel.loadState {
                
            case .idle, .loading :
                LoadingView(message: "Recherche…")
                    .frame(minHeight: Styles.stateHeight)
            
            case .failed(let message) :
                ErrorStateView(message: message) {
                    
                    Task { await viewModel.search() }
                    
                }
                .frame(minHeight: Styles.stateHeight)
            
            case .loaded :
                
                VStack(alignment: .leading, spacing: Styles.innerSpacing) {
                    
                    Text(viewModel.sectionTitle)
                        .zakfitFont(Styles.sectionFont)
                        .foregroundStyle(Styles.secondaryColor)
                    
                    Divider()
                    
                    if viewModel.isEmpty {
                        
                        Text(viewModel.emptyMessage)
                            .zakfitFont(Styles.noteFont)
                            .foregroundStyle(Styles.secondaryColor)
                        
                    } else {
                        
                        ForEach(viewModel.results) { food in
                            
                            // Toucher un aliment ouvrira sa fiche (quantité, repas) avec F14
                            FoodRow(food: food)
                            
                        }
                        
                    }
                    
                }
                
            }
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.l
    static let innerSpacing = AppToken.Spacing.s
    static let chipSpacing = AppToken.Spacing.xs
    static let padding = AppToken.Spacing.xl3
    static let fieldPadding = AppToken.Spacing.l
    static let fieldHeight = AppToken.Size.field
    static let fieldRadius = AppToken.Radius.field
    static let fieldFill = AppColor.Field.fill
    static let fieldBorder = AppColor.Border.field
    static let dash = AppToken.Scale.primitive4 + AppToken.Scale.primitive2
    static let dashGap = AppToken.Scale.primitive4
    static let clearIconSize = AppToken.Spacing.s
    static let clearFill = AppColor.Border.field
    static let iconSize = AppToken.Size.iconSmall
    static let stateHeight = AppToken.Scale.primitive240
    static let background = AppColor.Background.raised
    static let titleFont = AppFont.Title.title2
    static let titleColor = AppColor.Text.primary
    static let valueFont = AppFont.Text.body
    static let trayFont = AppFont.Text.subhead
    static let sectionFont = AppFont.Text.subhead
    static let noteFont = AppFont.Text.footnote
    static let secondaryColor = AppColor.Text.secondary
    static let cancelColor = AppColor.Accent.text
    static let animationDuration = AppToken.Animation.fast
    // Boutons de la barre du haut : couleur de base, jamais l'orange de l'app
    static let toolbarButtonColor = AppColor.Text.primary
    
}

#Preview {
    
    AddFoodScreen(foodService: PreviewFoodService())
    
}
