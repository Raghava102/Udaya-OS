/* Udaya OS installer slideshow (Calamares, slideshowAPI 2).
   Pictures are theme wallpapers, copied in as slide1..5 when the ISO is built. */
import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    function onActivate() { advance.running = true }
    function onLeave() { advance.running = false }

    Timer {
        id: advance
        interval: 8000
        repeat: true
        running: false
        onTriggered: presentation.goToNextSlide()
    }

    component UdayaSlide: Slide {
        id: s
        property string picture
        property string heading
        property string body
        Rectangle { anchors.fill: parent; color: "#151126" }
        Image {
            anchors.fill: parent
            source: s.picture
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.35; color: "#00151126" }
                GradientStop { position: 1.0; color: "#f0151126" }
            }
        }
        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 36
            spacing: 10
            Text {
                text: s.heading
                color: "#ffffff"
                font.pixelSize: 30
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
                width: parent.width
            }
            Text {
                text: s.body
                color: "#e6def7"
                font.pixelSize: 17
                wrapMode: Text.WordWrap
                width: parent.width
                lineHeight: 1.2
            }
        }
    }

    UdayaSlide {
        picture: "slide1.webp"
        heading: "Welcome to Udaya OS"
        body: "A fresh start for your computer: quick even on 2 GB laptops, and friendly for everyone. This takes a few minutes."
    }
    UdayaSlide {
        picture: "slide2.webp"
        heading: "Make it yours"
        body: "41 themes, 12 wallpapers each. Meta + Ctrl + Shift + Space for the next theme, Meta + Ctrl + Space for the next wallpaper."
    }
    UdayaSlide {
        picture: "slide3.webp"
        heading: "Type in your language"
        body: "Telugu and Hindi typing are built in. Ctrl + Space switches between English and your language."
    }
    UdayaSlide {
        picture: "slide4.webp"
        heading: "Your apps in one click"
        body: "Udaya Welcome installs app packs for students, developers, creators, gamers and more. Discover has thousands more."
    }
    UdayaSlide {
        picture: "slide5.webp"
        heading: "Safe by default"
        body: "The firewall is on, security updates install themselves, and snapshots let you undo a change that went wrong."
    }
}
