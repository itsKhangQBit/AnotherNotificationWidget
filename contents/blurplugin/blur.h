// blur.h
#pragma once
#include <QObject>
#include <QWindow>
#include <QRegion>
#include <QHash>
#include <qqmlregistration.h>

class BgBlur : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit BgBlur(QObject *parent = nullptr);
    Q_INVOKABLE void setBlur(QWindow *window, qreal x, qreal y, qreal w, qreal h, qreal radius);
    Q_INVOKABLE void clearBlur(QWindow *window);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void applyRegion(QWindow *window);
    QHash<QWindow *, QRegion> m_regions;
};
