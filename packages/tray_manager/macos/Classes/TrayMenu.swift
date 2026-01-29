//
//  TrayMenu.swift
//  tray_manager
//
//  Created by Lijy91 on 2022/5/8.
//

import AppKit

public class TrayMenu: NSMenu, NSMenuDelegate {
    public var onMenuItemClick:((NSMenuItem) -> Void)?
    
    public override init(title: String) {
        super.init(title: title)
    }
    
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public init(_ args: [String: Any]) {
        super.init(title: "")
        
        guard let items = args["items"] as? [NSDictionary] else {
            return
        }
        
        for item in items {
            guard let itemDict = item as? [String: Any],
                  let id = itemDict["id"] as? Int,
                  let type = itemDict["type"] as? String else {
                continue
            }
            
            let label = itemDict["label"] as? String ?? ""
            let toolTip = itemDict["toolTip"] as? String ?? ""
            let checked = itemDict["checked"] as? Bool
            let disabled = itemDict["disabled"] as? Bool ?? true
            
            let menuItem: NSMenuItem
            
            if type == "separator" {
                menuItem = NSMenuItem.separator()
            } else {
                menuItem = NSMenuItem()
            }
            
            menuItem.tag = id
            menuItem.title = label
            menuItem.toolTip = toolTip
            menuItem.isEnabled = !disabled
            menuItem.action = !disabled ? #selector(statusItemMenuButtonClicked) : nil
            menuItem.target = self
            
            switch type {
            case "separator":
                break
            case "submenu":
                if let submenuDict = itemDict["submenu"] as? NSDictionary,
                   let submenuArgs = submenuDict as? [String: Any] {
                    let submenu = TrayMenu(submenuArgs)
                    submenu.onMenuItemClick = { [weak self] (menuItem: NSMenuItem) in
                        self?.statusItemMenuButtonClicked(menuItem)
                    }
                    self.setSubmenu(submenu, for: menuItem)
                }
                break
            case "checkbox":
                if let checked = checked {
                    menuItem.state = checked ? .on : .off
                } else {
                    menuItem.state = .mixed
                }
                break
            default:
                break
            }
            self.addItem(menuItem)
        }
        self.delegate = self
    }
    
    @objc func statusItemMenuButtonClicked(_ sender: Any?) {
        guard let menuItem = sender as? NSMenuItem,
              let onMenuItemClick = onMenuItemClick else {
            return
        }
        onMenuItemClick(menuItem)
    }
    
    // NSMenuDelegate
    
    public func menuDidClose(_ menu: NSMenu) {
        
    }
}
