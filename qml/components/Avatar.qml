import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/Util.js" as Util

// A round picture of a person, or their initials on their colour.
Item {
    id: root
    property string name: ""
    property string color: "#888888"
    property string source: ""
    property real size: Theme.iconSizeMedium
    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.color || "#888888"
        visible: img.status !== Image.Ready
        Label {
            anchors.centerIn: parent
            text: Util.initials(root.name)
            color: "white"
            font.pixelSize: root.size * 0.4
            font.bold: true
        }
    }
    Image {
        id: img
        anchors.fill: parent
        source: root.source ? client.absoluteUrl(root.source) : ""
        sourceSize.width: width
        sourceSize.height: height
        fillMode: Image.PreserveAspectCrop
        visible: status === Image.Ready
        layer.enabled: visible
        layer.effect: ShaderEffect {
            fragmentShader: "
                varying highp vec2 qt_TexCoord0;
                uniform sampler2D source;
                uniform lowp float qt_Opacity;
                void main() {
                    lowp vec4 c = texture2D(source, qt_TexCoord0);
                    highp vec2 d = qt_TexCoord0 - vec2(0.5);
                    gl_FragColor = c * qt_Opacity * (1.0 - smoothstep(0.48, 0.5, length(d)));
                }"
        }
    }
}
