// Ajouter un aliment (modale .sheet, depuis le menu « + ») : onglets en puces Rechercher / Mes aliments, fiche de l'aliment, cadre des aliments choisis, « Terminé · n aliments ».

import SwiftUI

struct AddFoodScreen: View {
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: AddFoodViewModel
    @FocusState private var isSearchFocused: Bool
    
    // Nombre d'aliments enregistrés, pour le toast de la barre d'onglets
    let onAdded: (Int) -> Void
    
    init(foodService: any FoodServicing, mealService: any MealServicing, goalService: any GoalServicing, onAdded: @escaping (Int) -> Void) {
        
        _viewModel = State(initialValue: AddFoodViewModel(service: foodService, mealService: mealService, goalService: goalService))
        self.onAdded = onAdded
        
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
            .safeAreaInset(edge: .bottom) { bottomBar }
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
                    
                    // Des aliments choisis : confirmation avant de les perdre
                    Button(role: .close) { if viewModel.requestClose() { dismiss() } }
                        .accessibilityLabel("Fermer")
                        .tint(Styles.toolbarButtonColor)
                    
                }
                
            }
            
        }
        .onChange(of: viewModel.searchText) { _, _ in viewModel.scheduleSearch() }
        .onChange(of: viewModel.tab) { _, _ in viewModel.tabChanged() }
        .task { await viewModel.loadGoal() }
        // Glisser vers le bas ne ferme pas la modale tant que des aliments attendent
        .interactiveDismissDisabled(!viewModel.selection.isEmpty)
        .sheet(item: $viewModel.presentedFood) { food in
            
            FoodDetailScreen(food: food, mealType: viewModel.mealType, dailyCalories: viewModel.dailyCalories) { selected in
                
                viewModel.add(selected)
                
            }
            .presentationDragIndicator(.visible)
            
        }
        .alert("Arrêter l'ajout ?", isPresented: $viewModel.isCloseConfirmationPresented) {
            
            Button("Arrêter", role: .destructive) { dismiss() }
            Button("Continuer", role: .cancel) { }
            
        } message: {
            
            Text(viewModel.closeMessage)
            
        }
        
    }
    
    // Bas de la modale : toast du dernier ajout, erreur d'envoi, « Terminé · n aliments »
    @ViewBuilder
    private var bottomBar: some View {
        
        if !viewModel.selection.isEmpty || viewModel.toastMessage != nil {
            
            VStack(spacing: Styles.innerSpacing) {
                
                if let message = viewModel.toastMessage {
                    
                    Toast(message: message, actionTitle: "Annuler") { viewModel.undoLastAdd() }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    
                }
                
                if let error = viewModel.saveError {
                    
                    ErrorBanner(title: "Ajout impossible", message: error)
                    
                }
                
                if !viewModel.selection.isEmpty {
                    
                    AppButton(title: viewModel.finishTitle, isLoading: viewModel.isSaving) {
                        
                        Task {
                            
                            guard let added = await viewModel.finish() else { return }
                            
                            onAdded(added)
                            dismiss()
                            
                        }
                        
                    }
                    
                }
                
            }
            .padding(.horizontal, Styles.padding)
            .padding(.bottom, Styles.innerSpacing)
            .animation(.easeOut(duration: Styles.animationDuration), value: viewModel.toastMessage)
            
        }
        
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
    
    // Cadre en pointillés des aliments choisis : nombre, total des kcal, puis chaque aliment avec son repas
    @ViewBuilder
    private var selectionTray: some View {
        
        Group {
            
            if viewModel.selection.isEmpty {
                
                Text("Aucun aliment sélectionné")
                    .zakfitFont(Styles.trayFont)
                    .foregroundStyle(Styles.secondaryColor)
                    .frame(maxWidth: .infinity, minHeight: Styles.fieldHeight)
                
            } else {
                
                VStack(spacing: Styles.innerSpacing) {
                    
                    HStack {
                        
                        Text(viewModel.selectionTitle)
                        Spacer()
                        Text(viewModel.selectionKcalText)
                        
                    }
                    .zakfitFont(Styles.noteFont)
                    .foregroundStyle(Styles.secondaryColor)
                    
                    ForEach(viewModel.selection) { food in
                        
                        SelectedFoodRow(food: food)
                        
                    }
                    
                }
                .padding(Styles.fieldPadding)
                
            }
            
        }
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
                            
                            // Toucher un aliment (ou son « + ») ouvre sa fiche
                            Button { viewModel.open(food) } label: {
                                
                                FoodRow(food: food)
                                    .contentShape(Rectangle())
                                
                            }
                            .buttonStyle(.plain)
                            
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
    static let clearIconSize = AppToken.Size.iconMini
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
    
    AddFoodScreen(foodService: PreviewFoodService(), mealService: PreviewMealService(), goalService: PreviewGoalService()) { _ in }
    
}
