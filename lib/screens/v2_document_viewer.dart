import 'package:flutter/material.dart';

class V2DocumentViewer extends StatelessWidget {
  static const Color _antiqueGold = Color(0xFFD4AF37);
  static const Color _ivoryCream = Color(0xFFF3EAD8);
  static const Color _inkColor = Color(0xFF23160C);
  static const Color _pencilColor = Color(0xFF473F37);

  final String title;
  final String body;
  final String bgImagePath;
  final bool isBook;
  final String? marginNote;
  final VoidCallback onCloseTap;

  const V2DocumentViewer({
    super.key,
    required this.title,
    required this.body,
    required this.bgImagePath,
    required this.isBook,
    this.marginNote,
    required this.onCloseTap,
  });

  static Future<void> show({
    required BuildContext context,
    required String title,
    required String body,
    required String bgImagePath,
    required bool isBook,
    String? marginNote,
    required VoidCallback onCloseTap,
  }) async {
    bool closeNotified = false;
    void notifyCloseOnce() {
      if (closeNotified) return;
      closeNotified = true;
      onCloseTap();
    }

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: const Color.fromARGB(215, 6, 6, 10),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return V2DocumentViewer(
          title: title,
          body: body,
          bgImagePath: bgImagePath,
          isBook: isBook,
          marginNote: marginNote,
          onCloseTap: notifyCloseOnce,
        );
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );

    notifyCloseOnce();
  }

  void _handleClose(BuildContext context) {
    onCloseTap();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleClose(context),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 24.0,
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final double cardWidth = constraints.maxWidth;
                        final double maxAvailHeight =
                            constraints.maxHeight.isFinite
                            ? constraints.maxHeight
                            : cardWidth * 1.48;
                        final double cardHeight =
                            maxAvailHeight < cardWidth * 1.48
                            ? maxAvailHeight
                            : cardWidth * 1.48;

                        final EdgeInsets contentPadding = isBook
                            ? EdgeInsets.fromLTRB(
                                cardWidth * 0.14,
                                cardHeight * 0.07,
                                cardWidth * 0.17,
                                cardHeight * 0.08,
                              )
                            : EdgeInsets.fromLTRB(
                                cardWidth * 0.21,
                                cardHeight * 0.08,
                                cardWidth * 0.20,
                                cardHeight * 0.08,
                              );

                        return SizedBox(
                          width: cardWidth,
                          height: cardHeight,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color.fromARGB(170, 123, 91, 56),
                                width: 1.4,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color.fromARGB(210, 0, 0, 0),
                                  blurRadius: 28,
                                  offset: Offset(0, 12),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12.6),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Positioned.fill(
                                    child: Image.asset(
                                      bgImagePath,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.center,
                                      gaplessPlayback: true,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return _buildParchmentFallback();
                                          },
                                    ),
                                  ),
                                  const Positioned.fill(
                                    child: IgnorePointer(
                                      child: ColoredBox(
                                        color: Color.fromARGB(
                                          34,
                                          245,
                                          232,
                                          200,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SingleChildScrollView(
                                    padding: contentPadding,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Icon(
                                          isBook
                                              ? Icons.menu_book_outlined
                                              : Icons.history_edu_outlined,
                                          size: 24,
                                          color: const Color.fromARGB(
                                            170,
                                            74,
                                            48,
                                            26,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          title,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily: 'serif',
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                            color: _inkColor,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Center(
                                          child: Container(
                                            width: 84,
                                            height: 1.2,
                                            color: const Color.fromARGB(
                                              125,
                                              74,
                                              48,
                                              26,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          body,
                                          style: const TextStyle(
                                            fontFamily: 'serif',
                                            fontSize: 15,
                                            height: 1.55,
                                            color: _inkColor,
                                          ),
                                        ),
                                        if (marginNote != null &&
                                            marginNote!.isNotEmpty) ...[
                                          const SizedBox(height: 24),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: 16,
                                              right: 12,
                                            ),
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: Transform.rotate(
                                                angle: -0.025,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 8,
                                                        left: 8,
                                                        right: 4,
                                                        bottom: 4,
                                                      ),
                                                  decoration:
                                                      const BoxDecoration(
                                                        border: Border(
                                                          top: BorderSide(
                                                            color:
                                                                Color.fromARGB(
                                                                  70,
                                                                  79,
                                                                  72,
                                                                  64,
                                                                ),
                                                            width: 0.9,
                                                          ),
                                                        ),
                                                      ),
                                                  child: Text(
                                                    marginNote!,
                                                    textAlign: TextAlign.right,
                                                    style: const TextStyle(
                                                      fontFamily: 'serif',
                                                      fontSize: 13.5,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      height: 1.4,
                                                      letterSpacing: 0.2,
                                                      color: _pencilColor,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    top: 10,
                                    right: 10,
                                    child: Material(
                                      color: const Color.fromARGB(
                                        215,
                                        22,
                                        16,
                                        12,
                                      ),
                                      shape: const CircleBorder(
                                        side: BorderSide(
                                          color: Color.fromARGB(
                                            180,
                                            212,
                                            175,
                                            55,
                                          ),
                                          width: 1.1,
                                        ),
                                      ),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () => _handleClose(context),
                                        child: const Padding(
                                          padding: EdgeInsets.all(7.0),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: _antiqueGold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _handleClose(context),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(215, 20, 16, 14),
                        foregroundColor: _ivoryCream,
                        side: const BorderSide(
                          color: _antiqueGold,
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: _antiqueGold,
                      ),
                      label: const Text(
                        'Kapat',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    ),
    );
  }

  Widget _buildParchmentFallback() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEBD9B4), Color(0xFFD5BC8E)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color.fromARGB(95, 110, 74, 42),
                width: 1,
              ),
            ),
          ),
          if (isBook)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 24,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color.fromARGB(105, 58, 36, 18),
                      Color.fromARGB(35, 58, 36, 18),
                      Color.fromARGB(0, 58, 36, 18),
                    ],
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(left: 14),
                    width: 1,
                    color: const Color.fromARGB(90, 74, 48, 26),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
