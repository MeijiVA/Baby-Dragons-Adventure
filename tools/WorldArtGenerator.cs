using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

namespace BabyDragonAreaArt
{
	public static class WorldArtGenerator
	{
		private const int AtlasFrameWidth = 256;
		private const int AtlasFrameHeight = 224;

		public static void Generate(string projectRoot)
		{
			string backgroundOutput = Path.Combine(projectRoot, "assets", "backgrounds", "areas");
			Directory.CreateDirectory(backgroundOutput);

			string[] sourceNames = {
				"forest_continuation.png",
				"forest_continuation_02.png",
				"forest_continuation_03.png",
				"forest_continuation_04.png",
				"forest_continuation_05.png",
				"forest_continuation_06.png"
			};
			string[] areaNames = {
				"natnat_forest",
				"dion_village",
				"dragon_lady_mountain_castle",
				"daddys_castle_prison"
			};
			float[][] palettes = {
				new float[] { 1.00f, 1.00f, 1.00f },
				new float[] { 0.72f, 0.74f, 0.78f },
				new float[] { 0.65f, 0.68f, 0.72f },
				new float[] { 0.51f, 0.58f, 0.72f }
			};

			for (int area = 0; area < areaNames.Length; area++)
			{
				for (int variation = 0; variation < sourceNames.Length; variation++)
				{
					string sourcePath = Path.Combine(projectRoot, "assets", "backgrounds", sourceNames[variation]);
					using (Bitmap source = new Bitmap(sourcePath))
					using (Bitmap backdrop = area < 2
						? Tint(source, palettes[area][0], palettes[area][1], palettes[area][2])
						: Colorize(source, palettes[area][0], palettes[area][1], palettes[area][2]))
					using (Graphics graphics = Graphics.FromImage(backdrop))
					{
						graphics.SmoothingMode = SmoothingMode.AntiAlias;
						graphics.CompositingQuality = CompositingQuality.HighQuality;
						if (area == 1 || area == 2) DrawNeutralScenery(graphics, variation, area);
						if (area == 3) DrawPrison(graphics, variation);

						string name = areaNames[area] + "_" + (variation + 1).ToString("00") + ".jpg";
						SaveJpeg(backdrop, Path.Combine(backgroundOutput, name));
						string previousPng = Path.ChangeExtension(Path.Combine(backgroundOutput, name), ".png");
						if (File.Exists(previousPng)) File.Delete(previousPng);
						string previousImport = previousPng + ".import";
						if (File.Exists(previousImport)) File.Delete(previousImport);
					}
				}
			}

			string platformSource = Path.Combine(projectRoot, "assets", "backgrounds", "grass_earth_platform.png");
			string[] terrainNames = {
				"forest_grass_earth.png",
				"village_grass_earth.png",
				"mountain_stone_earth.png",
				"prison_stone_floor.png"
			};
			float[][] terrainPalettes = {
				new float[] { 1.00f, 1.00f, 1.00f },
				new float[] { 1.12f, 1.02f, 0.86f },
				new float[] { 0.67f, 0.70f, 0.82f },
				new float[] { 0.50f, 0.57f, 0.68f }
			};
			for (int area = 0; area < terrainNames.Length; area++)
			{
				using (Bitmap source = new Bitmap(platformSource))
				using (Bitmap terrain = area < 2
					? Tint(source, terrainPalettes[area][0], terrainPalettes[area][1], terrainPalettes[area][2])
					: Colorize(source, terrainPalettes[area][0], terrainPalettes[area][1], terrainPalettes[area][2]))
				using (Graphics graphics = Graphics.FromImage(terrain))
				{
					graphics.SmoothingMode = SmoothingMode.AntiAlias;
					if (area == 2) AddRockFacets(graphics, terrain.Width);
					if (area == 3) AddPrisonMortar(graphics, terrain.Width);
					terrain.Save(Path.Combine(backgroundOutput, terrainNames[area]), ImageFormat.Png);
				}
			}

			BuildAnimationAtlas(projectRoot);
			BuildShopStall(projectRoot);
		}

		private static Bitmap Tint(Bitmap source, float red, float green, float blue)
		{
			Bitmap result = new Bitmap(source.Width, source.Height, PixelFormat.Format32bppArgb);
			using (Graphics graphics = Graphics.FromImage(result))
			using (ImageAttributes attributes = new ImageAttributes())
			{
				ColorMatrix matrix = new ColorMatrix(new float[][] {
					new float[] { red, 0, 0, 0, 0 },
					new float[] { 0, green, 0, 0, 0 },
					new float[] { 0, 0, blue, 0, 0 },
					new float[] { 0, 0, 0, 1, 0 },
					new float[] { 0, 0, 0, 0, 1 }
				});
				attributes.SetColorMatrix(matrix, ColorMatrixFlag.Default, ColorAdjustType.Bitmap);
				graphics.CompositingMode = CompositingMode.SourceCopy;
				graphics.DrawImage(source, new Rectangle(0, 0, source.Width, source.Height),
					0, 0, source.Width, source.Height, GraphicsUnit.Pixel, attributes);
			}
			return result;
		}

		private static Bitmap Colorize(Bitmap source, float red, float green, float blue)
		{
			Bitmap result = new Bitmap(source.Width, source.Height, PixelFormat.Format32bppArgb);
			using (Graphics graphics = Graphics.FromImage(result))
			using (ImageAttributes attributes = new ImageAttributes())
			{
				ColorMatrix matrix = new ColorMatrix(new float[][] {
					new float[] { red * 0.299f, green * 0.299f, blue * 0.299f, 0, 0 },
					new float[] { red * 0.587f, green * 0.587f, blue * 0.587f, 0, 0 },
					new float[] { red * 0.114f, green * 0.114f, blue * 0.114f, 0, 0 },
					new float[] { 0, 0, 0, 1, 0 },
					new float[] { 0, 0, 0, 0, 1 }
				});
				attributes.SetColorMatrix(matrix, ColorMatrixFlag.Default, ColorAdjustType.Bitmap);
				graphics.CompositingMode = CompositingMode.SourceCopy;
				graphics.DrawImage(source, new Rectangle(0, 0, source.Width, source.Height),
					0, 0, source.Width, source.Height, GraphicsUnit.Pixel, attributes);
			}
			return result;
		}

		private static void SaveJpeg(Bitmap image, string path)
		{
			ImageCodecInfo encoder = Array.Find(ImageCodecInfo.GetImageEncoders(),
				codec => codec.FormatID == ImageFormat.Jpeg.Guid);
			using (EncoderParameters parameters = new EncoderParameters(1))
			{
				parameters.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, 92L);
				image.Save(path, encoder, parameters);
			}
		}

		private static void DrawNeutralScenery(Graphics graphics, int variation, int area)
		{
			using (SolidBrush sky = new SolidBrush(Color.FromArgb(255, 92, 99, 108)))
			using (SolidBrush distant = new SolidBrush(Color.FromArgb(255, 70, 76, 86)))
			using (SolidBrush near = new SolidBrush(Color.FromArgb(255, 54, 59, 68)))
			using (SolidBrush trunk = new SolidBrush(Color.FromArgb(255, 43, 47, 54)))
			using (SolidBrush ground = new SolidBrush(Color.FromArgb(255, 48, 53, 61)))
			{
				graphics.FillRectangle(sky, 0, 0, 1774, 887);
				int shift = variation * 17;
				FillPolygon(graphics, distant, new Point[] {
					new Point(-80, 590), new Point(260 + shift, 330), new Point(520 + shift, 590)
				});
				FillPolygon(graphics, distant, new Point[] {
					new Point(410, 590), new Point(890 + shift, 285), new Point(1260, 590)
				});
				FillPolygon(graphics, near, new Point[] {
					new Point(900, 610), new Point(1330 - shift, 370), new Point(1850, 610)
				});
				for (int index = 0; index < 9; index++)
				{
					int x = 60 + index * 220 + (variation % 3) * 19;
					int y = 410 + (index % 2) * 22;
					graphics.FillRectangle(trunk, x - 12, y + 82, 24, 160);
					graphics.FillEllipse(near, x - 78, y - 18, 156, 126);
					graphics.FillEllipse(near, x - 48, y - 64, 96, 92);
				}
				graphics.FillRectangle(ground, 0, 704, 1774, 183);
			}
		}

		private static void DrawVillage(Graphics graphics, int variation)
		{
			using (SolidBrush shade = new SolidBrush(Color.FromArgb(74, 50, 42, 34)))
			using (SolidBrush wall = new SolidBrush(Color.FromArgb(174, 235, 201, 140)))
			using (SolidBrush wallLight = new SolidBrush(Color.FromArgb(160, 255, 230, 176)))
			using (SolidBrush roof = new SolidBrush(Color.FromArgb(188, 132, 65, 46)))
			using (SolidBrush roofLight = new SolidBrush(Color.FromArgb(175, 178, 91, 56)))
			using (SolidBrush window = new SolidBrush(Color.FromArgb(190, 71, 66, 54)))
			using (Pen outline = new Pen(Color.FromArgb(138, 76, 51, 35), 5))
			using (Pen timber = new Pen(Color.FromArgb(120, 255, 228, 166), 3))
			{
				int[] positions = { 170 + variation * 31, 640 + variation * 19, 1220 + variation * 27, 1540 - variation * 13 };
				for (int index = 0; index < positions.Length; index++)
				{
					int x = positions[index];
					int y = 410 + (index % 2) * 26;
					int width = 112 + (index % 2) * 20;
					int height = 88 + (index % 3) * 8;
					graphics.FillEllipse(shade, x - 8, y + height - 3, width + 20, 20);
					graphics.FillRectangle(index % 2 == 0 ? wall : wallLight, x, y, width, height);
					graphics.DrawRectangle(outline, x, y, width, height);
					FillPolygon(graphics, roof, new Point[] {
						new Point(x - 15, y + 8), new Point(x + width / 2, y - 51),
						new Point(x + width + 15, y + 8)
					});
					graphics.DrawLine(outline, x - 15, y + 8, x + width / 2, y - 51);
					graphics.DrawLine(outline, x + width / 2, y - 51, x + width + 15, y + 8);
					graphics.FillRectangle(window, x + 17, y + 30, 20, 27);
					graphics.FillRectangle(window, x + width - 40, y + 30, 20, 27);
					graphics.FillRectangle(roofLight, x + width / 2 - 11, y + height - 48, 23, 48);
					graphics.DrawLine(timber, x + 8, y + 15, x + width - 8, y + 15);
					graphics.DrawLine(timber, x + 12, y + height - 8, x + width - 12, y + height - 8);
				}
			}
		}

		private static void DrawMountainCastle(Graphics graphics, int variation, bool showCastle)
		{
			using (SolidBrush farMountain = new SolidBrush(Color.FromArgb(112, 55, 49, 80)))
			using (SolidBrush nearMountain = new SolidBrush(Color.FromArgb(145, 44, 43, 69)))
			using (SolidBrush snow = new SolidBrush(Color.FromArgb(122, 211, 210, 232)))
			using (SolidBrush castle = new SolidBrush(Color.FromArgb(218, 48, 43, 63)))
			using (SolidBrush tower = new SolidBrush(Color.FromArgb(226, 37, 34, 52)))
			using (SolidBrush window = new SolidBrush(Color.FromArgb(236, 255, 190, 96)))
			using (Pen edge = new Pen(Color.FromArgb(160, 169, 151, 190), 5))
			{
				int shift = variation * 23;
				FillPolygon(graphics, farMountain, new Point[] {
					new Point(-80, 590), new Point(250 + shift, 214), new Point(475 + shift, 590)
				});
				FillPolygon(graphics, farMountain, new Point[] {
					new Point(310, 598), new Point(760 + shift, 163), new Point(1190, 598)
				});
				FillPolygon(graphics, nearMountain, new Point[] {
					new Point(820, 605), new Point(1260 - shift, 257), new Point(1810, 605)
				});
				FillPolygon(graphics, snow, new Point[] {
					new Point(250 + shift, 214), new Point(332 + shift, 310), new Point(290 + shift, 292),
					new Point(255 + shift, 332), new Point(215 + shift, 295)
				});
				FillPolygon(graphics, snow, new Point[] {
					new Point(760 + shift, 163), new Point(850 + shift, 274), new Point(810 + shift, 256),
					new Point(762 + shift, 306), new Point(720 + shift, 260)
				});
				if (!showCastle) return;
				int cx = 880 + variation * 9;
				graphics.FillRectangle(castle, cx - 118, 344, 236, 184);
				graphics.FillRectangle(tower, cx - 145, 290, 76, 238);
				graphics.FillRectangle(tower, cx + 69, 272, 76, 256);
				FillPolygon(graphics, tower, new Point[] {
					new Point(cx - 160, 292), new Point(cx - 107, 218), new Point(cx - 54, 292)
				});
				FillPolygon(graphics, tower, new Point[] {
					new Point(cx + 54, 274), new Point(cx + 107, 198), new Point(cx + 160, 274)
				});
				graphics.DrawLine(edge, cx - 118, 344, cx + 118, 344);
				for (int index = -1; index <= 1; index++)
					graphics.FillRectangle(window, cx + index * 64 - 9, 390, 18, 38);
				graphics.FillRectangle(window, cx - 19, 462, 38, 66);
			}
		}

		private static void DrawPrison(Graphics graphics, int variation)
		{
			using (SolidBrush shade = new SolidBrush(Color.FromArgb(138, 23, 29, 47)))
			using (SolidBrush wall = new SolidBrush(Color.FromArgb(156, 61, 68, 87)))
			using (SolidBrush stone = new SolidBrush(Color.FromArgb(130, 113, 120, 139)))
			using (SolidBrush opening = new SolidBrush(Color.FromArgb(102, 20, 25, 41)))
			using (Pen mortar = new Pen(Color.FromArgb(105, 188, 195, 205), 4))
			using (Pen bars = new Pen(Color.FromArgb(222, 29, 32, 43), 15))
			using (Pen barLight = new Pen(Color.FromArgb(185, 150, 158, 173), 3))
			{
				graphics.FillRectangle(shade, 0, 0, 1774, 887);
				graphics.FillRectangle(wall, 0, 526, 1774, 361);
				for (int y = 548; y < 887; y += 66)
				{
					graphics.DrawLine(mortar, 0, y, 1774, y);
					int offset = ((y / 66) % 2) * 68;
					for (int x = offset; x < 1774; x += 136)
						graphics.DrawLine(mortar, x, y - 66, x, y);
				}
				int[] openings = { 332 + variation * 14, 1310 - variation * 11 };
				foreach (int x in openings)
				{
					graphics.FillEllipse(opening, x - 92, 250, 184, 274);
					graphics.FillRectangle(opening, x - 92, 385, 184, 139);
					for (int offset = -54; offset <= 54; offset += 36)
					{
						graphics.DrawLine(bars, x + offset, 319, x + offset, 526);
						graphics.DrawLine(barLight, x + offset - 3, 322, x + offset - 3, 523);
					}
					graphics.DrawLine(bars, x - 92, 396, x + 92, 396);
					graphics.DrawLine(bars, x - 92, 466, x + 92, 466);
				}
				for (int x = 70; x < 1774; x += 280)
				{
					graphics.FillRectangle(stone, x, 500, 48, 31);
					graphics.FillRectangle(stone, x + 122, 500, 48, 31);
				}
			}
		}

		private static void AddRockFacets(Graphics graphics, int width)
		{
			Random random = new Random(83);
			using (SolidBrush facet = new SolidBrush(Color.FromArgb(68, 220, 218, 232)))
			using (SolidBrush dark = new SolidBrush(Color.FromArgb(55, 47, 42, 64)))
			{
				for (int index = 0; index < 130; index++)
				{
					int x = random.Next(width);
					int y = random.Next(275, 570);
					int size = random.Next(5, 23);
					graphics.FillEllipse(index % 3 == 0 ? dark : facet, x, y, size, size / 2 + 2);
				}
			}
		}

		private static void AddPrisonMortar(Graphics graphics, int width)
		{
			using (Pen mortar = new Pen(Color.FromArgb(75, 20, 28, 44), 5))
			using (Pen edge = new Pen(Color.FromArgb(60, 211, 216, 224), 3))
			{
				for (int y = 292; y < 590; y += 48)
				{
					graphics.DrawLine(mortar, 0, y, width, y);
					graphics.DrawLine(edge, 0, y + 4, width, y + 4);
					int offset = ((y / 48) % 2) * 110;
					for (int x = offset; x < width; x += 220)
						graphics.DrawLine(mortar, x, y - 48, x, y);
				}
			}
		}

		private static void BuildAnimationAtlas(string projectRoot)
		{
			string[] names = {
				"Idle_Hold_Bottle.png",
				"Walk_Hold_Bottle.png",
				"Run_Hold_Bottle.png",
				"Jump_Hold_Bottle (2).png",
				"Hurt.png",
				"Shoot_Milk_Attack.png",
				"Dash_Hold_Bottle.png"
			};
			int[] frameCounts = { 4, 8, 8, 4, 4, 6, 6 };
			using (Bitmap atlas = new Bitmap(AtlasFrameWidth * 8, AtlasFrameHeight * names.Length, PixelFormat.Format32bppArgb))
			using (Graphics graphics = Graphics.FromImage(atlas))
			{
				graphics.Clear(Color.Transparent);
				graphics.CompositingMode = CompositingMode.SourceOver;
				graphics.CompositingQuality = CompositingQuality.HighQuality;
				graphics.InterpolationMode = InterpolationMode.HighQualityBicubic;
				graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
				for (int row = 0; row < names.Length; row++)
				{
					string sourcePath = Path.Combine(projectRoot, names[row]);
					using (Bitmap source = new Bitmap(sourcePath))
					{
						float frameWidth = (float)source.Width / frameCounts[row];
						float leftPad = (AtlasFrameWidth - frameWidth) * 0.5f;
						float topPad = (AtlasFrameHeight - source.Height) * 0.5f;
						for (int frame = 0; frame < frameCounts[row]; frame++)
						{
							RectangleF destination = new RectangleF(
								frame * AtlasFrameWidth + leftPad,
								row * AtlasFrameHeight + topPad,
								frameWidth,
								source.Height);
							RectangleF sourceFrame = new RectangleF(frame * frameWidth, 0, frameWidth, source.Height);
							graphics.DrawImage(source, destination, sourceFrame, GraphicsUnit.Pixel);
						}
					}
				}
				string output = Path.Combine(projectRoot, "assets", "characters", "baby_dragon_all_animations.png");
				atlas.Save(output, ImageFormat.Png);
			}
		}

		private static void BuildShopStall(string projectRoot)
		{
			using (Bitmap sprite = new Bitmap(512, 384, PixelFormat.Format32bppArgb))
			using (Graphics graphics = Graphics.FromImage(sprite))
			{
				graphics.Clear(Color.Transparent);
				graphics.SmoothingMode = SmoothingMode.AntiAlias;
				graphics.CompositingQuality = CompositingQuality.HighQuality;
				using (SolidBrush outline = new SolidBrush(Color.FromArgb(255, 67, 39, 31)))
				using (SolidBrush wood = new SolidBrush(Color.FromArgb(255, 139, 77, 45)))
				using (SolidBrush woodLight = new SolidBrush(Color.FromArgb(255, 190, 126, 67)))
				using (SolidBrush cream = new SolidBrush(Color.FromArgb(255, 255, 235, 190)))
				using (SolidBrush red = new SolidBrush(Color.FromArgb(255, 198, 83, 59)))
				using (SolidBrush green = new SolidBrush(Color.FromArgb(255, 91, 132, 67)))
				using (SolidBrush glass = new SolidBrush(Color.FromArgb(255, 124, 206, 214)))
				using (SolidBrush milk = new SolidBrush(Color.FromArgb(255, 250, 248, 230)))
				using (SolidBrush shadow = new SolidBrush(Color.FromArgb(78, 35, 29, 30)))
				using (Pen trim = new Pen(Color.FromArgb(255, 67, 39, 31), 10))
				using (Font signFont = new Font("Segoe UI", 25, FontStyle.Bold, GraphicsUnit.Pixel))
				{
					graphics.FillEllipse(shadow, 48, 331, 416, 34);
					FillRoundRect(graphics, outline, 72, 131, 368, 212, 24);
					FillRoundRect(graphics, wood, 82, 141, 348, 192, 19);
					FillRoundRect(graphics, woodLight, 95, 220, 322, 106, 13);
					graphics.FillRectangle(wood, 84, 252, 345, 35);
					graphics.DrawLine(trim, 89, 286, 423, 286);
					graphics.DrawLine(trim, 106, 295, 106, 329);
					graphics.DrawLine(trim, 405, 295, 405, 329);

					FillPolygon(graphics, outline, new Point[] {
						new Point(42, 119), new Point(94, 31), new Point(418, 31), new Point(470, 119)
					});
					FillPolygon(graphics, cream, new Point[] {
						new Point(58, 112), new Point(103, 44), new Point(409, 44), new Point(454, 112)
					});
					for (int stripe = 0; stripe < 6; stripe++)
					{
						int x = 91 + stripe * 66;
						FillPolygon(graphics, stripe % 2 == 0 ? red : green, new Point[] {
							new Point(x, 45), new Point(x + 33, 45), new Point(x + 56, 110), new Point(x + 8, 110)
						});
					}
					graphics.DrawLine(trim, 49, 116, 463, 116);

					FillRoundRect(graphics, outline, 147, 7, 218, 61, 16);
					FillRoundRect(graphics, woodLight, 155, 14, 202, 47, 11);
					SizeF title = graphics.MeasureString("ATE MJ", signFont);
					graphics.DrawString("ATE MJ", signFont, outline, (512 - title.Width) / 2, 20);

					FillRoundRect(graphics, outline, 147, 181, 75, 65, 11);
					FillRoundRect(graphics, cream, 154, 187, 61, 52, 8);
					FillRoundRect(graphics, outline, 257, 176, 76, 70, 12);
					FillRoundRect(graphics, glass, 264, 183, 62, 56, 9);
					graphics.FillRectangle(milk, 274, 191, 42, 34);
					graphics.FillRectangle(red, 278, 177, 34, 12);
					FillRoundRect(graphics, outline, 356, 188, 55, 58, 12);
					FillRoundRect(graphics, green, 362, 194, 43, 46, 9);
					graphics.FillEllipse(cream, 166, 197, 34, 30);
					graphics.DrawLine(trim, 152, 124, 152, 216);
					graphics.DrawLine(trim, 360, 124, 360, 216);
				}
				string output = Path.Combine(projectRoot, "assets", "characters", "ate_mj_shop_stall.png");
				sprite.Save(output, ImageFormat.Png);
			}
		}

		private static void FillPolygon(Graphics graphics, Brush brush, Point[] points)
		{
			graphics.FillPolygon(brush, points);
		}

		private static void FillRoundRect(Graphics graphics, Brush brush, int x, int y, int width, int height, int radius)
		{
			using (GraphicsPath path = new GraphicsPath())
			{
				path.AddArc(x, y, radius * 2, radius * 2, 180, 90);
				path.AddArc(x + width - radius * 2, y, radius * 2, radius * 2, 270, 90);
				path.AddArc(x + width - radius * 2, y + height - radius * 2, radius * 2, radius * 2, 0, 90);
				path.AddArc(x, y + height - radius * 2, radius * 2, radius * 2, 90, 90);
				path.CloseFigure();
				graphics.FillPath(brush, path);
			}
		}
	}
}
