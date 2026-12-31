#include "blur.h"
#include <KWindowEffects>
#include <QPainterPath>
#include <QEvent>
#include <QPointer>
#include <QTimer>

BgBlur::BgBlur(QObject *parent)
: QObject(parent)
{
}

void BgBlur::setBlur(QWindow *window, qreal x, qreal y, qreal w, qreal h, qreal radius)
{
    if (!window || w <= 0 || h <= 0) {
        return;
    }

    const bool firstTime = !m_regions.contains(window);

    QPainterPath path;
    path.addRoundedRect(QRectF(x, y, w, h), radius, radius);
    m_regions[window] = QRegion(path.toFillPolygon(QTransform()).toPolygon());

    if (firstTime) {
        window->installEventFilter(this);
        connect(window, &QObject::destroyed, this, [this, window]() {
            m_regions.remove(window);
        });
    }

    applyRegion(window);
}

void BgBlur::clearBlur(QWindow *window)
{
    if (!window) {
        return;
    }
    m_regions.remove(window);
    window->removeEventFilter(this);
    KWindowEffects::enableBlurBehind(window, false);
}

void BgBlur::applyRegion(QWindow *window)
{
    if (!window || !window->isVisible() || !m_regions.contains(window)) {
        return;
    }
    KWindowEffects::enableBlurBehind(window, true, m_regions.value(window));
}

bool BgBlur::eventFilter(QObject *watched, QEvent *event)
{
    // Let PlasmaCore.Dialog process the event first...
    bool res = QObject::eventFilter(watched, event);

    if (auto *win = qobject_cast<QWindow *>(watched)) {
        switch (event->type()) {
            case QEvent::Show:
            case QEvent::Resize:
            case QEvent::Move:
            case QEvent::Expose:
            case QEvent::PlatformSurface: {
                // 1. Re-apply IMMEDIATELY on the exact same frame (kills the 00:07 flicker!)
                if (win->isVisible()) {
                    applyRegion(win);
                }
                // 2. Also re-apply after Dialog's queued theme update
                QPointer<QWindow> safeWin(win);
                QTimer::singleShot(0, this, [this, safeWin]() {
                    if (safeWin && safeWin->isVisible()) {
                        applyRegion(safeWin);
                    }
                });
                break;
            }
            default:
                break;
        }
    }
    return res;
}

