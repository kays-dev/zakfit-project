// Champ de choix : libellé au-dessus, menu natif d'Apple (Picker) dans le style des champs du design system.

import SwiftUI

struct PickerField<Value: Hashable>: View {
    
    let label: String
    @Binding var selection: Value
    let options: [Value]
    let title: (Value) -> String
    
    @ScaledMetric(relativeTo: .body) private var iconSize = AppToken.Size.iconSmall
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: Styles.spacing) {
            
            Text(label)
                .zakfitFont(Styles.labelFont)
                .foregroundStyle(Styles.labelColor)
            
            // Menu natif : la liste et la coche viennent du système
            Menu {
                
                Picker(label, selection: $selection) {
                    
                    ForEach(options, id: \.self) { option in
                        
                        Text(title(option)).tag(option)
                        
                    }
                    
                }
                
            } label: {
                
                HStack {
                    
                    Text(title(selection))
                        .zakfitFont(Styles.valueFont)
                        .foregroundStyle(Styles.valueColor)
                    
                    Spacer()
                    
                    AppImage.Icon.chevronsUpDown.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: iconSize, height: iconSize)
                        .foregroundStyle(Styles.iconColor)
                        .accessibilityHidden(true)
                    
                }
                .padding(.horizontal, Styles.horizontalPadding)
                .frame(minHeight: Styles.height)
                .background(Styles.fill, in: RoundedRectangle(cornerRadius: Styles.radius))
                .overlay(RoundedRectangle(cornerRadius: Styles.radius).stroke(Styles.border, lineWidth: AppToken.Border.thin))
                .contentShape(Rectangle())
                
            }
            .accessibilityLabel(label)
            .accessibilityValue(title(selection))
            
        }
        
    }
    
}

fileprivate struct Styles {
    
    static let spacing = AppToken.Spacing.xs2
    static let horizontalPadding = AppToken.Spacing.l
    static let height = AppToken.Size.field
    static let radius = AppToken.Radius.field
    static let labelFont = AppFont.Text.subhead
    static let labelColor = AppColor.Text.secondary
    static let valueFont = AppFont.Text.body
    static let valueColor = AppColor.Text.primary
    static let iconColor = AppColor.Text.secondary
    static let fill = AppColor.Field.fill
    static let border = AppColor.Border.field
    
}

#Preview {
    
    PickerField(label: "Genre", selection: .constant(Gender.female), options: Gender.allCases) { $0.title }
        .padding()
        .background(AppColor.Background.base)
    
}
