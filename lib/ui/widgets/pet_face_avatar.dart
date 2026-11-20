import 'package:flutter/material.dart';

import '../../core/constants/game_constants.dart';
import '../../models/pet.dart';
import 'pet_painter.dart';

class PetFaceAvatar extends StatelessWidget {
  final PetSpecies species;
  final double size;

  const PetFaceAvatar({super.key, required this.species, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final paintSize = size * 2.15;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size / 2),
        child: OverflowBox(
          minWidth: paintSize,
          maxWidth: paintSize,
          minHeight: paintSize,
          maxHeight: paintSize,
          alignment: const Alignment(0.0, -0.32),
          child: CustomPaint(
            size: Size(paintSize, paintSize),
            painter: PetPainter(
              species: species,
              stage: PetStage.adult,
              xpProgress: 0.0,
              breathOffset: 0.0,
              animValue: 0.25,
              isBlinking: false,
              isFeeding: false,
              isEvolving: false,
            ),
          ),
        ),
      ),
    );
  }
}
