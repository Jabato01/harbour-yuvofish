import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/Util.js" as Util

// Six weeks from the Monday before the 1st. Days with events get dots in
// the colours of their first events.
Column {
    id: root
    property date month: new Date()
    property date selected: new Date()
    property var eventsByDay: ({})
    signal daySelected(date day)
    width: parent ? parent.width : Screen.width

    readonly property date gridStart: Util.startOfWeek(new Date(month.getFullYear(), month.getMonth(), 1))
    readonly property real cell: width / 7

    Row {
        Repeater {
            model: 7
            Label {
                width: root.cell
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryHighlightColor
                text: Qt.locale().dayName((index + 1) % 7, Locale.NarrowFormat)
            }
        }
    }

    Grid {
        columns: 7
        Repeater {
            model: 42
            BackgroundItem {
                id: cellItem
                width: root.cell
                height: root.cell * 0.85
                property date day: Util.addDays(root.gridStart, index)
                property bool inMonth: day.getMonth() === root.month.getMonth()
                property bool isToday: Util.sameDay(day, new Date())
                property bool isSelected: Util.sameDay(day, root.selected)
                property var evs: root.eventsByDay[Util.isoDate(day)] || []
                highlighted: down || isSelected

                Rectangle {
                    anchors.centerIn: dayLabel
                    width: Math.min(cellItem.width, cellItem.height) * 0.75
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.color: Theme.highlightColor
                    border.width: cellItem.isToday ? 2 : 0
                }
                Label {
                    id: dayLabel
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Theme.paddingSmall }
                    text: cellItem.day.getDate()
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: cellItem.isToday
                    color: cellItem.isSelected ? Theme.highlightColor
                         : cellItem.inMonth ? Theme.primaryColor : Theme.secondaryColor
                    opacity: cellItem.inMonth ? 1 : 0.5
                }
                Row {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.paddingSmall }
                    spacing: 2
                    Repeater {
                        model: Math.min(cellItem.evs.length, 4)
                        Rectangle {
                            width: Theme.paddingSmall
                            height: width
                            radius: width / 2
                            color: cellItem.evs[index].color || cellItem.evs[index].calendar_color || Theme.highlightColor
                        }
                    }
                }
                onClicked: root.daySelected(cellItem.day)
            }
        }
    }
}
