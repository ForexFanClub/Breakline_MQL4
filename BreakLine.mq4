//+------------------------------------------------------------------+
//|                                                     BreakLine.mq4 |
//|                                            Signup Expert co. ltd. |
//|                                        https://www.signup.expert/ |
//+------------------------------------------------------------------+
#property copyright "Signup Expert co. ltd."
#property link      "https://www.signupexpert.co.th/"
#property version   "1.0.0"
#property strict
#property indicator_chart_window

enum on_off
  {
   ON = 1,                          // ON
   OFF = 0                          // OFF
  };
enum h_t
  {
   h_line = 1,                      // Horizontal Line
   t_line = 0                       // Trend Line
  };
enum A_select
  {
   i0on = 1,                        // Touch
   i0off = 0                        // Close Break
  };

enum line
  {
   dash = 1,                        // Dash
   dot = 2,                         // Dot
   dashdot = 3,                     // Dash Dot
   dashdotdot = 4                   // Dash Dot Dot
  };

enum corner
  {
   topl = 0,   //Top Left
   topr = 1,   //Top Right
   botl = 2,   //Bottom Left
   botr = 3    //Bottom Right
  };

extern string line_conf = "≪ Line Settings ≫";
extern h_t l_style = 0;                      // Line Display Style
extern color linecolorres = C'0,90,180';   // Resistance Line Color
extern int linewidthres00 = 1;              // Resistance Line Width
extern color linecolorsup = C'180,0,90';    // Support Line Color
extern int linewidthsup00 = 1;              // Support Line Width

extern string alert_conf = "≪ Alert Settings ≫";
extern A_select a_select = 1;               // Alert Timing
extern line line_style = 2;                 // Line Style After Alert
extern string alert_tool = "≪ Alert Notification Settings ≫";
extern on_off e_mail = 0;                   // Email Notification
extern on_off push_alert = 0;               // Push Notification

extern corner display = botr;                // Panel Display Position

// 高DPI対応フォントサイズ設定
extern string UI_conf = "≪ UI Font Settings ≫";
extern int UI_FontSize = 11;                    // UI Font Size (100%=8-9, 150%=6-7)
extern string UI_help = "※Windows 150% scaling: Use 6-7 for UI";

// Optimized variables
int display_position;
int X_Position, Y_Position, X_Distance, Y_Distance;
int panel_x, panel_y;

color line_color_res, line_color_sup;
int line_width_res00, line_width_sup00;
int line_width_res01 = 1, line_width_sup01 = 1;

string line_res = "Resistance(Trend)";
string line_sup = "Support(Trend)";
int obj_style = 2;                  // OBJ_TREND: 2

// Alert counters
int res_alert_count = 0, sup_alert_count = 0;

// Button control variables
int AL_cl = 0, RS_cl = 0, RL_cl = 0, SL_cl = 0;

// Constants for UI elements
int visible_time = OBJ_PERIOD_M1 | OBJ_PERIOD_M5 | OBJ_PERIOD_M15 | OBJ_PERIOD_M30 | OBJ_PERIOD_H1 | OBJ_PERIOD_H4 | OBJ_PERIOD_D1;

string button_name[8] = {"LJP_ALbTn", "Yellow_ALbTn", "Blue_ALbTn", "Red_ALbTn", "Alt_ALbTn", "Rss_ALbTn","Spt_ALbTn","Rst_ALbTn"};
string button_text[8] = {"BreakLine","OFF","ON","ON","Alert","Resistance","Support","Reset"};
int button_Xsize[8] = {160, 50, 50, 50, 109, 109, 109, 160};
int button_Ysize[8] = {32, 28, 28, 28, 28, 28, 28, 28};
int botton_Xdist[8] = {0, 0, 0, 0, 51, 51, 51, 0};
int botton_Ydist[8] = {0, 36, 66, 96, 36, 66, 96, 126};

string obj_state;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
  {
   display_position = (int)display;
   
   // Initialize line colors and widths
   line_color_res = linecolorres;
   line_color_sup = linecolorsup;
   line_width_res00 = linewidthres00;
   line_width_sup00 = linewidthsup00;
   
   // Load saved state
   LoadObjectState();
   
   // Set panel position based on display corner
   SetPanelPosition();
   
   // Clean up existing objects
   CleanupObjects();
   
   // Create UI elements
   CreateUserInterface();
   
   // Create support and resistance lines
   CreateSupportResistanceLines();
   
   // Restore saved state
   RestoreObjectState();
   
   EventSetTimer(1); // Run OnTimer every 1 second
   
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                       |
//+------------------------------------------------------------------+
int deinit()
  {
   // Save state on specific uninitialize reasons
   if(UninitializeReason() == 3 || UninitializeReason() == 9)
     {
      SaveObjectState();
     }
   
   // Clean up objects on program removal
   if(UninitializeReason() == 1 || UninitializeReason() == 2)
     {
      CleanupAllObjects();
     }
   
   EventKillTimer();
   FileDelete("AL_obj_state.txt");
   
   return(0);
  }

//+------------------------------------------------------------------+
//| Chart event handler                                              |
//+------------------------------------------------------------------+
void OnChartEvent(const int chart_id, const long& lparam, const double& dparam, const string& sparam)
  {
   // Update panel position
   panel_y = (int)(ObjectGetInteger(0,"panel_ALbTn",OBJPROP_YDISTANCE));
   panel_x = (int)(ObjectGetInteger(0,"panel_ALbTn",OBJPROP_XDISTANCE));
   
   // Handle line property changes
   HandleLineChanges(chart_id, sparam);
   
   // Handle button clicks
   HandleButtonClicks(chart_id, sparam);
   
   // Handle object selection
   HandleObjectSelection(chart_id);
   
   // Handle delete key press
   HandleDeleteKey(chart_id, lparam);
   
   // Handle panel interactions
   HandlePanelInteractions(chart_id, sparam);
  }

//+------------------------------------------------------------------+
//| Timer function                                                   |
//+------------------------------------------------------------------+
void OnTimer()
  {
   Sleep(1000);
   ObjectSetInteger(NULL, "Rst_ALbTn", OBJPROP_STATE, false);
   return;
  }

//+------------------------------------------------------------------+
//| Start function for calculations                                  |
//+------------------------------------------------------------------+
int start()
  {
   int limit = Bars - IndicatorCounted() - 1;
   
   // Process alerts for trend lines
   if(l_style != 1)
     {
      ProcessTrendLineAlerts(limit);
     }
   else
     {
      ProcessHorizontalLineAlerts(limit);
     }
   
   return(0);
  }

//+------------------------------------------------------------------+
//| Load object state from file                                     |
//+------------------------------------------------------------------+
void LoadObjectState()
  {
   int handle = FileOpen("AL_obj_state.txt", FILE_READ|FILE_WRITE|FILE_TXT);
   if(handle > 0)
     {
      obj_state = FileReadString(handle);
      FileClose(handle);
     }
  }

//+------------------------------------------------------------------+
//| Save object state to file                                       |
//+------------------------------------------------------------------+
void SaveObjectState()
  {
   obj_state = IntegerToString(ObjectGetInteger(NULL, "Yellow_ALbTn", OBJPROP_STATE));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, "Blue_ALbTn", OBJPROP_STATE));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, "Red_ALbTn", OBJPROP_STATE));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, line_res, OBJPROP_STYLE));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, line_sup, OBJPROP_STYLE));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, line_res, OBJPROP_WIDTH));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, line_sup, OBJPROP_WIDTH));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, line_res, OBJPROP_COLOR));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, line_sup, OBJPROP_COLOR));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, "panel_ALbTn", OBJPROP_XDISTANCE));
   obj_state += "," + IntegerToString(ObjectGetInteger(NULL, "panel_ALbTn", OBJPROP_YDISTANCE));
   obj_state += "," + IntegerToString((int)linecolorres);
   obj_state += "," + IntegerToString((int)linecolorsup);
   
   int handle = FileOpen("AL_obj_state.txt", FILE_READ|FILE_WRITE|FILE_TXT);
   if(handle > 0)
     {
      FileWriteString(handle, obj_state);
      FileClose(handle);
     }
   else
     {
      Print("FileOpenError");
     }
  }

//+------------------------------------------------------------------+
//| Set panel position based on display corner                      |
//+------------------------------------------------------------------+
void SetPanelPosition()
  {
   switch(display_position)
     {
      case 0: // Top Left
         panel_x = 5;
         panel_y = 100;
         X_Distance = -1;
         Y_Distance = -1;
         break;
      case 1: // Top Right
         panel_x = 166;
         panel_y = 25;
         X_Distance = 1;
         Y_Distance = -1;
         break;
      case 2: // Bottom Left
         panel_x = 5;
         panel_y = 205;
         X_Distance = -1;
         Y_Distance = 1;
         break;
      case 3: // Bottom Right
         panel_x = 166;  // PidProと同じx座標
         panel_y = 205;  // PidProの真下に配置
         X_Distance = 1;
         Y_Distance = 1;
         break;
     }
  }

//+------------------------------------------------------------------+
//| Clean up existing objects                                       |
//+------------------------------------------------------------------+
void CleanupObjects()
  {
   for(int i = ObjectsTotal() - 1; i >= 0; i--)
     {
      string ObjName = ObjectName(i);
      if(StringFind(ObjName, "ALbTn") >= 0 || StringFind(ObjName, "ALController") >= 0)
         ObjectDelete(NULL, ObjName);
     }
  }

//+------------------------------------------------------------------+
//| Clean up all objects                                           |
//+------------------------------------------------------------------+
void CleanupAllObjects()
  {
   for(int i = ObjectsTotal() - 1; i >= 0; i--)
     {
      string ObjName = ObjectName(i);
      if(StringFind(ObjName, "ALbTn") >= 0 || StringFind(ObjName, "ALController") >= 0)
         ObjectDelete(ObjName);
     }
   ObjectDelete(NULL, "Support(Trend)");
   ObjectDelete(NULL, "Support(Horizontal)");
   ObjectDelete(NULL, "Resistance(Trend)");
   ObjectDelete(NULL, "Resistance(Horizontal)");
  }

//+------------------------------------------------------------------+
//| Create user interface                                           |
//+------------------------------------------------------------------+
void CreateUserInterface()
  {
   // Create movable panel
   create_button("panel_ALbTn", "BreakLine", panel_x, panel_y, 160, 32);
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_STATE, 0);
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_SELECTABLE, true);
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_SELECTED, true);
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_BGCOLOR, C'29,17,12');
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_COLOR, clrWhite);
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_BORDER_COLOR, clrWhite);
   ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_ZORDER, 1);
   
   // Update panel position
   panel_y = (int)(ObjectGetInteger(0, "panel_ALbTn", OBJPROP_YDISTANCE));
   panel_x = (int)(ObjectGetInteger(0, "panel_ALbTn", OBJPROP_XDISTANCE));
   
   // Create main controller background
   ObjectCreate(0, "ALController", OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(NULL, "ALController", OBJPROP_CORNER, display_position);
   ObjectSetInteger(NULL, "ALController", OBJPROP_BGCOLOR, White);
   ObjectSetInteger(NULL, "ALController", OBJPROP_SELECTABLE, false);
   ObjectSetInteger(NULL, "ALController", OBJPROP_SELECTED, false);
   ObjectSetInteger(NULL, "ALController", OBJPROP_XSIZE, 168);
   ObjectSetInteger(NULL, "ALController", OBJPROP_YSIZE, 163);
   ObjectSetInteger(NULL, "ALController", OBJPROP_XDISTANCE, panel_x + (X_Distance * 4));
   ObjectSetInteger(NULL, "ALController", OBJPROP_YDISTANCE, panel_y + (Y_Distance * 4));
   ObjectSetInteger(NULL, "ALController", OBJPROP_BACK, false);
   ObjectSetInteger(NULL, "ALController", OBJPROP_HIDDEN, true);
   ObjectSetInteger(NULL, "ALController", OBJPROP_TIMEFRAMES, visible_time);
   
   // Create buttons
   for(int i = 0; i < ArraySize(button_name); i++)
     {
      create_button(button_name[i], button_text[i], 
                   panel_x - (X_Distance * botton_Xdist[i]), 
                   panel_y - (Y_Distance * botton_Ydist[i]), 
                   button_Xsize[i], button_Ysize[i]);
      ObjectSetString(NULL, button_name[i], OBJPROP_FONT, "Segoe UI");
      ObjectSetInteger(NULL, button_name[i], OBJPROP_FONTSIZE, UI_FontSize);
      
      if(i == 0)
        {
         ObjectSetInteger(NULL, button_name[i], OBJPROP_STATE, 0);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, C'29,17,12');
         ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, White);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_BORDER_COLOR, clrWhite);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_STATE, false);
        }
      else if(i >= 1 && i < 4)
        {
         if(i == 1)
           {
            continue;
           }
         else if(i == 2)
           {
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, line_color_res);
            ObjectSetInteger(NULL, button_name[i], OBJPROP_STATE, true);
            ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, clrWhite);
           }
         else if(i == 3)
           {
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, line_color_sup);
            ObjectSetInteger(NULL, button_name[i], OBJPROP_STATE, true);
            ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, clrWhite);
           }
        }
      else
        {
         // Alert、Resistance、Supportラベルの色設定（リセットボタンを除く）
         if(i >= 4 && i <= 6)
           {
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, C'240,240,240');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, C'80,80,80');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BORDER_COLOR, C'200,200,200');
           }
         else if(i == 7)
           {
            // リセットボタンは通常のボタンデザイン
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, C'248,248,248');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, C'80,80,80');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BORDER_COLOR, C'169,169,169');
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Create support and resistance lines                            |
//+------------------------------------------------------------------+
void CreateSupportResistanceLines()
  {
   // Determine line type and clean up opposite type
   if(l_style == true)
     {
      line_res = "Resistance(Horizontal)";
      line_sup = "Support(Horizontal)";
      obj_style = 1;  // OBJ_HLINE: 1
      ObjectDelete(NULL, "Resistance(Trend)");
      ObjectDelete(NULL, "Support(Trend)");
     }
   else
     {
      line_res = "Resistance(Trend)";
      line_sup = "Support(Trend)";
      obj_style = 2;  // OBJ_TREND: 2
      ObjectDelete(NULL, "Resistance(Horizontal)");
      ObjectDelete(NULL, "Support(Horizontal)");
     }
   
   // Create resistance line
   CreateLine(line_res, 
             High[iHighest(NULL, 0, 2, WindowBarsPerChart()/10 * 3, 1)], 
             line_color_res, 
             line_width_res00);
   
   // Create support line
   CreateLine(line_sup, 
             Low[iLowest(NULL, 0, 2, WindowBarsPerChart()/10 * 3, 1)], 
             line_color_sup, 
             line_width_sup00);
  }

//+------------------------------------------------------------------+
//| Create a line with specified parameters                         |
//+------------------------------------------------------------------+
void CreateLine(string name, double price, color lineColor, int width)
  {
   ObjectCreate(NULL, name, obj_style, 0, 
               Time[WindowBarsPerChart()/2], price, 
               Time[1], price);
   ObjectSetInteger(NULL, name, OBJPROP_COLOR, lineColor);
   ObjectSetInteger(NULL, name, OBJPROP_STYLE, 0);
   ObjectSetInteger(NULL, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(NULL, name, OBJPROP_BACK, false);
   ObjectSetInteger(NULL, name, OBJPROP_SELECTABLE, true);
   ObjectSetInteger(NULL, name, OBJPROP_SELECTED, true);
   ObjectSetInteger(NULL, name, OBJPROP_HIDDEN, true);
   ObjectSetInteger(NULL, name, OBJPROP_ZORDER, 0);
   ObjectSetInteger(NULL, name, OBJPROP_RAY_RIGHT, true);
  }

//+------------------------------------------------------------------+
//| Restore object state from saved data                           |
//+------------------------------------------------------------------+
void RestoreObjectState()
  {
   if(obj_state == "") return;
   
   // Parse saved state
   string states[];
   int count = StringSplit(obj_state, ',', states);
   
   if(count >= 13)
     {
      int yb = (int)states[0];
      int bb = (int)states[1];
      int rb = (int)states[2];
      int bl = (int)states[3];
      int rl = (int)states[4];
      int blw = (int)states[5];
      int rlw = (int)states[6];
      int blc = (int)states[7];
      int rlc = (int)states[8];
      int px = (int)states[9];
      int py = (int)states[10];
      
      // Restore button states
      RestoreButtonStates(yb, bb, rb);
      
      // Restore line properties
      RestoreLineProperties(bl, rl, blw, rlw, blc, rlc);
      
      // Restore panel position
      RestorePanelPosition(px, py);
     }
  }

//+------------------------------------------------------------------+
//| Restore button states                                           |
//+------------------------------------------------------------------+
void RestoreButtonStates(int yb, int bb, int rb)
  {
   if(yb == 1)
     {
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_STATE, 1);
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_BGCOLOR, C'180,90,0');
      ObjectSetString(NULL, "Yellow_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_COLOR, clrWhite);
      AL_cl = 1;
     }
   
   if(bb == 0)
     {
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_STATE, 0);
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_COLOR, C'80,80,80');
      ObjectSetString(NULL, "Blue_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectDelete(NULL, line_res);
      RL_cl = 1;
     }
   
   if(rb == 0)
     {
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_STATE, 0);
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_COLOR, C'80,80,80');
      ObjectSetString(NULL, "Red_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectDelete(NULL, line_sup);
      SL_cl = 1;
     }
  }

//+------------------------------------------------------------------+
//| Restore line properties                                         |
//+------------------------------------------------------------------+
void RestoreLineProperties(int bl, int rl, int blw, int rlw, int blc, int rlc)
  {
   if(bl != 0)
     {
      ObjectSetInteger(NULL, line_res, OBJPROP_STYLE, bl);
      ObjectSetInteger(NULL, line_res, OBJPROP_WIDTH, line_width_res01);
      res_alert_count = 1;
     }
   
   if(rl != 0)
     {
      ObjectSetInteger(NULL, line_sup, OBJPROP_STYLE, rl);
      ObjectSetInteger(NULL, line_sup, OBJPROP_WIDTH, line_width_sup01);
      sup_alert_count = 1;
     }
   
   if(blw != 0 && res_alert_count == 0)
     {
      line_width_res00 = blw;
      ObjectSetInteger(NULL, line_res, OBJPROP_WIDTH, line_width_res00);
     }
   
   if(rlw != 0 && sup_alert_count == 0)
     {
      line_width_sup00 = rlw;
      ObjectSetInteger(NULL, line_sup, OBJPROP_WIDTH, line_width_sup00);
     }
   
   if(blc != 0)
     {
      line_color_res = (color)blc;
      ObjectSetInteger(NULL, line_res, OBJPROP_COLOR, line_color_res);
      if(RL_cl == 0)
        {
         ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, line_color_res);
        }
     }
   
   if(rlc != 0)
     {
      line_color_sup = (color)rlc;
      ObjectSetInteger(NULL, line_sup, OBJPROP_COLOR, line_color_sup);
      if(SL_cl == 0)
        {
         ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, line_color_sup);
        }
     }
  }

//+------------------------------------------------------------------+
//| Restore panel position                                          |
//+------------------------------------------------------------------+
void RestorePanelPosition(int px, int py)
  {
   if(px != 0 || py != 0)
     {
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_XDISTANCE, px);
      ObjectSetInteger(NULL, "ALController", OBJPROP_XDISTANCE, px + (X_Distance * 4));
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_YDISTANCE, py);
      ObjectSetInteger(NULL, "ALController", OBJPROP_YDISTANCE, py + (Y_Distance * 4));
      
      for(int i = 0; i < ArraySize(button_name); i++)
        {
         ObjectSetInteger(NULL, button_name[i], OBJPROP_XDISTANCE, px - (X_Distance * botton_Xdist[i]));
         ObjectSetInteger(NULL, button_name[i], OBJPROP_YDISTANCE, py - (Y_Distance * botton_Ydist[i]));
        }
     }
  }

//+------------------------------------------------------------------+
//| Handle line property changes                                    |
//+------------------------------------------------------------------+
void HandleLineChanges(int chart_id, string sparam)
  {
   if(chart_id == CHARTEVENT_OBJECT_CHANGE && sparam == line_res)
     {
      line_color_res = (color)ObjectGetInteger(NULL, sparam, OBJPROP_COLOR);
      if(res_alert_count == 0)
        {
         line_width_res00 = (int)ObjectGetInteger(NULL, sparam, OBJPROP_WIDTH);
        }
      if(RL_cl == 0)
        {
         ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, line_color_res);
        }
     }
   
   if(chart_id == CHARTEVENT_OBJECT_CHANGE && sparam == line_sup)
     {
      line_color_sup = (color)ObjectGetInteger(NULL, sparam, OBJPROP_COLOR);
      if(sup_alert_count == 0)
        {
         line_width_sup00 = (int)ObjectGetInteger(NULL, sparam, OBJPROP_WIDTH);
        }
      if(SL_cl == 0)
        {
         ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, line_color_sup);
        }
     }
  }

//+------------------------------------------------------------------+
//| Handle button clicks                                            |
//+------------------------------------------------------------------+
void HandleButtonClicks(int chart_id, string sparam)
  {
   if(chart_id != CHARTEVENT_OBJECT_CLICK) return;
   
   // Handle individual button clicks
   if(sparam == "Yellow_ALbTn")
     {
      HandleAlertButton();
     }
   else if(sparam == "Blue_ALbTn")
     {
      HandleResistanceButton();
     }
   else if(sparam == "Red_ALbTn")
     {
      HandleSupportButton();
     }
   else if(sparam == "Rst_ALbTn")
     {
      HandleResetButton();
     }
   else if(StringFind(sparam, line_res) == 0 && res_alert_count != 0)
     {
      ObjectSetInteger(NULL, line_res, OBJPROP_STYLE, 0);
      ObjectSetInteger(NULL, line_res, OBJPROP_WIDTH, line_width_res00);
      res_alert_count = 0;
     }
   else if(StringFind(sparam, line_sup) == 0 && sup_alert_count != 0)
     {
      ObjectSetInteger(NULL, line_sup, OBJPROP_STYLE, 0);
      ObjectSetInteger(NULL, line_sup, OBJPROP_WIDTH, line_width_sup00);
      sup_alert_count = 0;
     }
  }

//+------------------------------------------------------------------+
//| Handle alert button                                             |
//+------------------------------------------------------------------+
void HandleAlertButton()
  {
   AL_cl++;
   if(AL_cl == 1)
     {
      ObjectSetString(NULL, "Yellow_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_BGCOLOR, C'180,90,0');
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_COLOR, clrWhite);
     }
   else if(AL_cl == 2)
     {
      ObjectSetString(NULL, "Yellow_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_COLOR, C'80,80,80');
      AL_cl = 0;
     }
  }

//+------------------------------------------------------------------+
//| Handle resistance button                                        |
//+------------------------------------------------------------------+
void HandleResistanceButton()
  {
   RL_cl++;
   if(RL_cl == 1)
     {
      ObjectSetString(NULL, "Blue_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_COLOR, C'80,80,80');
      ObjectDelete(NULL, "Resistance(Trend)");
      ObjectDelete(NULL, "Resistance(Horizontal)");
      res_alert_count = 0;
     }
   else if(RL_cl == 2)
     {
      ObjectSetString(NULL, "Blue_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, line_color_res);
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_COLOR, clrWhite);
      
      CreateLine(line_res, 
                High[iHighest(NULL, 0, 2, WindowBarsPerChart()/10 * 3, 1)], 
                line_color_res, 
                line_width_res00);
      
      RL_cl = 0;
     }
  }

//+------------------------------------------------------------------+
//| Handle support button                                           |
//+------------------------------------------------------------------+
void HandleSupportButton()
  {
   SL_cl++;
   if(SL_cl == 1)
     {
      ObjectSetString(NULL, "Red_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_COLOR, C'80,80,80');
      ObjectDelete(NULL, "Support(Trend)");
      ObjectDelete(NULL, "Support(Horizontal)");
      sup_alert_count = 0;
     }
   else if(SL_cl == 2)
     {
      ObjectSetString(NULL, "Red_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, line_color_sup);
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_COLOR, clrWhite);
      
      CreateLine(line_sup, 
                Low[iLowest(NULL, 0, 2, WindowBarsPerChart()/10 * 3, 1)], 
                line_color_sup, 
                line_width_sup00);
      
      SL_cl = 0;
     }
  }

//+------------------------------------------------------------------+
//| Handle reset button                                             |
//+------------------------------------------------------------------+
void HandleResetButton()
  {
   // Delete on/off buttons
   for(int i = ObjectsTotal() - 1; i >= 0; i--)
     {
      string ObjName = ObjectName(i);
      if(StringFind(ObjName, "Yellow") == 0 || 
         StringFind(ObjName, "Blue") == 0 || 
         StringFind(ObjName, "Red") == 0)
        {
         ObjectDelete(NULL, ObjName);
        }
     }
   
   // Delete lines
   ObjectDelete(NULL, "Support(Trend)");
   ObjectDelete(NULL, "Support(Horizontal)");
   ObjectDelete(NULL, "Resistance(Trend)");
   ObjectDelete(NULL, "Resistance(Horizontal)");
   
   // Reset counters
   AL_cl = 0;
   RL_cl = 0;
   SL_cl = 0;
   RS_cl = 0;
   
   // Recreate buttons
   RecreateButtons();
   
   // Recreate lines
   CreateSupportResistanceLines();
  }

//+------------------------------------------------------------------+
//| Recreate buttons after reset                                   |
//+------------------------------------------------------------------+
void RecreateButtons()
  {
   for(int i = 1; i < 4; i++)
     {
      if(i == 1)
        {
         create_button(button_name[i], button_text[i], 
                      panel_x - (X_Distance * botton_Xdist[i]), 
                      panel_y - (Y_Distance * botton_Ydist[i]), 
                      button_Xsize[i], button_Ysize[i]);
         ObjectSetString(NULL, button_name[i], OBJPROP_FONT, "Segoe UI");
         ObjectSetInteger(NULL, button_name[i], OBJPROP_FONTSIZE, UI_FontSize);
        }
      else if(i == 2)
        {
         create_button(button_name[i], button_text[i], 
                      panel_x - (X_Distance * botton_Xdist[i]), 
                      panel_y - (Y_Distance * botton_Ydist[i]), 
                      button_Xsize[i], button_Ysize[i]);
         ObjectSetString(NULL, button_name[i], OBJPROP_FONT, "Segoe UI");
         ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, line_color_res);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_STATE, true);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, clrWhite);
        }
      else if(i == 3)
        {
         create_button(button_name[i], button_text[i], 
                      panel_x - (X_Distance * botton_Xdist[i]), 
                      panel_y - (Y_Distance * botton_Ydist[i]), 
                      button_Xsize[i], button_Ysize[i]);
         ObjectSetString(NULL, button_name[i], OBJPROP_FONT, "Segoe UI");
         ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, line_color_sup);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_STATE, true);
         ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, clrWhite);
        }
      else
        {
         // Alert、Resistance、Supportラベルの色設定
         create_button(button_name[i], button_text[i], 
                      panel_x - (X_Distance * botton_Xdist[i]), 
                      panel_y - (Y_Distance * botton_Ydist[i]), 
                      button_Xsize[i], button_Ysize[i]);
         ObjectSetString(NULL, button_name[i], OBJPROP_FONT, "Segoe UI");
         
         if(i >= 4 && i <= 6)
           {
            // Alert、Resistance、Supportラベル
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, C'240,240,240');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, C'80,80,80');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BORDER_COLOR, C'200,200,200');
           }
         else if(i == 7)
           {
            // リセットボタンは通常のボタンデザイン
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BGCOLOR, C'248,248,248');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_COLOR, C'80,80,80');
            ObjectSetInteger(NULL, button_name[i], OBJPROP_BORDER_COLOR, C'169,169,169');
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Handle object selection                                         |
//+------------------------------------------------------------------+
void HandleObjectSelection(int chart_id)
  {
   if(chart_id == CHARTEVENT_OBJECT_CLICK)
     {
      for(int i = ObjectsTotal() - 1; i >= 0; i--)
        {
         string ObjName = ObjectName(i);
         // Only panel can be selected
         if((StringFind(ObjName, "panel") != 0 && StringFind(ObjName, "button") == 0) ||
            (StringFind(ObjName, "ALController") == 0))
           {
            ObjectSetInteger(NULL, ObjName, OBJPROP_SELECTABLE, false);
            ObjectSetInteger(NULL, ObjName, OBJPROP_SELECTED, false);
           }
         // Only panel, ON/OFF, and reset buttons can be pressed
         if(StringFind(ObjName, "panel") == 0 ||
            StringFind(ObjName, "LJP") == 0 ||
            StringFind(ObjName, "Alt") == 0 ||
            StringFind(ObjName, "Rss") == 0 ||
            StringFind(ObjName, "Spt") == 0)
           {
            ObjectSetInteger(NULL, ObjName, OBJPROP_STATE, false);
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Handle delete key press                                         |
//+------------------------------------------------------------------+
void HandleDeleteKey(int chart_id, long lparam)
  {
   if(chart_id == CHARTEVENT_KEYDOWN && lparam == 46)
     {
      int resline = 0, supline = 0;
      
      // Check if lines exist
      for(int i = ObjectsTotal() - 1; i >= 0; i--)
        {
         string ObjName = ObjectName(i);
         if(StringFind(ObjName, line_res) == 0) resline = 1;
         if(StringFind(ObjName, line_sup) == 0) supline = 1;
        }
      
      // Update button states based on line existence
      if(resline == 0)
        {
         ObjectDelete(NULL, "Blue_ALbTn");
         RL_cl = 1;
         create_button(button_name[2], "OFF", 
                      panel_x - (X_Distance * botton_Xdist[2]), 
                      panel_y - (Y_Distance * botton_Ydist[2]), 
                      button_Xsize[2], button_Ysize[2]);
         ObjectSetString(NULL, button_name[2], OBJPROP_FONT, "Segoe UI");
         ObjectSetInteger(NULL, button_name[2], OBJPROP_FONTSIZE, UI_FontSize);
         ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
         ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_COLOR, C'80,80,80');
        }
      
      if(supline == 0)
        {
         ObjectDelete(NULL, "Red_ALbTn");
         SL_cl = 1;
         create_button(button_name[3], "OFF", 
                      panel_x - (X_Distance * botton_Xdist[3]), 
                      panel_y - (Y_Distance * botton_Ydist[3]), 
                      button_Xsize[3], button_Ysize[3]);
         ObjectSetString(NULL, button_name[3], OBJPROP_FONT, "Segoe UI");
         ObjectSetInteger(NULL, button_name[3], OBJPROP_FONTSIZE, UI_FontSize);
         ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
         ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_COLOR, C'80,80,80');
        }
      
      // Recreate panel
      create_button("panel_ALbTn", "BreakLine", panel_x, panel_y, 160, 32);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_STATE, 0);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_SELECTABLE, true);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_SELECTED, true);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_BGCOLOR, C'29,17,12');
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_COLOR, clrWhite);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_BORDER_COLOR, clrWhite);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_ZORDER, 1);
      ObjectSetString(NULL, "panel_ALbTn", OBJPROP_FONT, "Segoe UI");
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_FONTSIZE, UI_FontSize);
     }
  }

//+------------------------------------------------------------------+
//| Handle panel interactions                                       |
//+------------------------------------------------------------------+
void HandlePanelInteractions(int chart_id, string sparam)
  {
   if((chart_id == CHARTEVENT_OBJECT_CLICK || chart_id == CHARTEVENT_OBJECT_DRAG) && 
      sparam == "panel_ALbTn")
     {
      // Clean up existing buttons
      for(int i = ObjectsTotal() - 1; i >= 0; i--)
        {
         string ObjName = ObjectName(i);
         if(((StringFind(ObjName, "panel") == -1) && (StringFind(ObjName, "ALbTn") >= 0)) || 
            (StringFind(ObjName, "ALController") >= 0))
            ObjectDelete(NULL, ObjName);
        }
      
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_XDISTANCE, panel_x);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_YDISTANCE, panel_y);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_BGCOLOR, C'29,17,12');
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_COLOR, clrWhite);
      ObjectSetInteger(NULL, "panel_ALbTn", OBJPROP_BORDER_COLOR, clrWhite);
      
      // Recreate UI
      CreateUserInterface();
      
      // Update button states
      UpdateButtonStates();
     }
  }

//+------------------------------------------------------------------+
//| Update button states                                            |
//+------------------------------------------------------------------+
void UpdateButtonStates()
  {
   // Update alert button
   if(AL_cl == 1)
     {
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_STATE, 1);
      ObjectSetString(NULL, "Yellow_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_BGCOLOR, C'180,90,0');
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_COLOR, clrWhite);
     }
   else
     {
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_STATE, 0);
      ObjectSetString(NULL, "Yellow_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Yellow_ALbTn", OBJPROP_COLOR, C'80,80,80');
     }
   
   // Update resistance button
   if(RL_cl == 1)
     {
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_STATE, 0);
      ObjectSetString(NULL, "Blue_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_COLOR, C'80,80,80');
     }
   else
     {
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_STATE, 1);
      ObjectSetString(NULL, "Blue_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_BGCOLOR, line_color_res);
      ObjectSetInteger(NULL, "Blue_ALbTn", OBJPROP_COLOR, clrWhite);
     }
   
   // Update support button
   if(SL_cl == 1)
     {
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_STATE, 0);
      ObjectSetString(NULL, "Red_ALbTn", OBJPROP_TEXT, "OFF");
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, C'248,248,248');
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_COLOR, C'80,80,80');
     }
   else
     {
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_STATE, 1);
      ObjectSetString(NULL, "Red_ALbTn", OBJPROP_TEXT, "ON");
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_BGCOLOR, line_color_sup);
      ObjectSetInteger(NULL, "Red_ALbTn", OBJPROP_COLOR, clrWhite);
     }
  }

//+------------------------------------------------------------------+
//| Process trend line alerts                                       |
//+------------------------------------------------------------------+
void ProcessTrendLineAlerts(int limit)
  {
   // Resistance trend line alerts
   if((a_select == i0off) && (ObjectGetValueByShift(line_res, 1)) > 0 && 
      ((ObjectGetValueByShift(line_res, 1)) < (iClose(NULL, 0, 1))) && (limit == 1))
     {
      ProcessAlert("Resistance", ObjectGetValueByShift(line_res, 1), iClose(NULL, 0, 1), "Close", true);
     }
   
   if((a_select == i0on) && (ObjectGetValueByShift(line_res, 0)) > 0 && 
      ((ObjectGetValueByShift(line_res, 0)) <= (iClose(NULL, 0, 0))) && (limit == 0))
     {
      ProcessAlert("Resistance", ObjectGetValueByShift(line_res, 0), iClose(NULL, 0, 0), "Current", true);
     }
   
   // Support trend line alerts
   if((a_select == i0off) && ((ObjectGetValueByShift(line_sup, 1)) > (iClose(NULL, 0, 1))) && (limit == 1))
     {
      ProcessAlert("Support", ObjectGetValueByShift(line_sup, 1), iClose(NULL, 0, 1), "Close", false);
     }
   
   if((a_select == i0on) && ((ObjectGetValueByShift(line_sup, 0)) >= (iClose(NULL, 0, 0))) && (limit == 0))
     {
      ProcessAlert("Support", ObjectGetValueByShift(line_sup, 0), iClose(NULL, 0, 0), "Current", false);
     }
  }

//+------------------------------------------------------------------+
//| Process horizontal line alerts                                  |
//+------------------------------------------------------------------+
void ProcessHorizontalLineAlerts(int limit)
  {
   // Resistance horizontal line alerts
   if((a_select == i0off) && (ObjectGet(line_res, OBJPROP_PRICE1)) > 0 && 
      ((ObjectGet(line_res, OBJPROP_PRICE1)) < (iClose(NULL, 0, 1))) && (limit == 1))
     {
      ProcessAlert("Resistance", ObjectGet(line_res, OBJPROP_PRICE1), iClose(NULL, 0, 1), "Close", true);
     }
   
   if((a_select == i0on) && (ObjectGet(line_res, OBJPROP_PRICE1)) > 0 && 
      ((ObjectGet(line_res, OBJPROP_PRICE1)) < (iClose(NULL, 0, 0))) && (limit == 0))
     {
      ProcessAlert("Resistance", ObjectGet(line_res, OBJPROP_PRICE1), iClose(NULL, 0, 0), "Current", true);
     }
   
   // Support horizontal line alerts
   if((a_select == i0off) && ((ObjectGet(line_sup, OBJPROP_PRICE1)) > (iClose(NULL, 0, 1))) && (limit == 1))
     {
      ProcessAlert("Support", ObjectGet(line_sup, OBJPROP_PRICE1), iClose(NULL, 0, 1), "Close", false);
     }
   
   if((a_select == i0on) && ((ObjectGet(line_sup, OBJPROP_PRICE1)) > (iClose(NULL, 0, 0))) && (limit == 0))
     {
      ProcessAlert("Support", ObjectGet(line_sup, OBJPROP_PRICE1), iClose(NULL, 0, 0), "Current", false);
     }
  }

//+------------------------------------------------------------------+
//| Process alert                                                   |
//+------------------------------------------------------------------+
void ProcessAlert(string lineType, double linePrice, double currentPrice, string priceType, bool isResistance)
  {
   if(AL_cl != 1) return;
   
   if(isResistance && res_alert_count == 0)
     {
      ObjectSetInteger(NULL, line_res, OBJPROP_STYLE, line_style);
      ObjectSetInteger(NULL, line_res, OBJPROP_WIDTH, line_width_res01);
      
      Alert(Symbol() + "(" + lineType + " Line) [" + DoubleToString(linePrice, 5) + "]\n\n",
            priceType + " price broke " + lineType + " line.\n\n",
            "Set Price = [" + DoubleToString(linePrice, 5) + "]\n\n",
            priceType + " Price = [" + DoubleToString(currentPrice, 5) + "]\n\n");
      
      if(e_mail == 1)
        {
         string title = Symbol() + "(" + lineType + " Line)";
         string text = priceType + " price broke " + DoubleToString(linePrice, 5) + ".";
         SendMail(title, text);
        }
      
      if(push_alert == 1)
        {
         SendNotification(Symbol() + "(" + lineType + " Line)\n" +
                         priceType + " price broke " + DoubleToString(linePrice, 5) + ".");
        }
      
      res_alert_count++;
     }
   else if(!isResistance && sup_alert_count == 0)
     {
      ObjectSetInteger(NULL, line_sup, OBJPROP_STYLE, line_style);
      ObjectSetInteger(NULL, line_sup, OBJPROP_WIDTH, line_width_sup01);
      
      Alert(Symbol() + "(" + lineType + " Line) [" + DoubleToString(linePrice, 5) + "]\n\n",
            priceType + " price broke " + lineType + " line.\n\n",
            "Set Price = [" + DoubleToString(linePrice, 5) + "]\n\n",
            priceType + " Price = [" + DoubleToString(currentPrice, 5) + "]\n\n");
      
      if(e_mail == 1)
        {
         string title = Symbol() + "(" + lineType + " Line)";
         string text = priceType + " price broke " + DoubleToString(linePrice, 5) + ".";
         SendMail(title, text);
        }
      
      if(push_alert == 1)
        {
         SendNotification(Symbol() + "(" + lineType + " Line)\n" +
                         priceType + " price broke " + DoubleToString(linePrice, 5) + ".");
        }
      
      sup_alert_count++;
     }
  }

//+------------------------------------------------------------------+
//| Create button function                                          |
//+------------------------------------------------------------------+
void create_button(string name, string text, int x, int y, int X, int Y)
  {
   int chart_id = 0;
   
   ObjectCreate(chart_id, name, OBJ_BUTTON, 0, 0, 0);
   ObjectSet(name, OBJPROP_COLOR, C'80,80,80');
   ObjectSet(name, OBJPROP_BACK, false);
   ObjectSet(name, OBJPROP_SELECTED, false);
   ObjectSet(name, OBJPROP_HIDDEN, true);
   ObjectSet(name, OBJPROP_ZORDER, 0);
   ObjectSetString(chart_id, name, OBJPROP_TEXT, text);
   ObjectSetString(chart_id, name, OBJPROP_FONT, "Segoe UI");
   ObjectSet(name, OBJPROP_FONTSIZE, UI_FontSize);
   ObjectSet(name, OBJPROP_CORNER, (int)display_position);
   ObjectSet(name, OBJPROP_XDISTANCE, x);
   ObjectSet(name, OBJPROP_YDISTANCE, y);
   ObjectSet(name, OBJPROP_XSIZE, X);
   ObjectSet(name, OBJPROP_YSIZE, Y);
   ObjectSet(name, OBJPROP_BGCOLOR, C'248,248,248');
   ObjectSet(name, OBJPROP_TIMEFRAMES, visible_time);
   
   // リセットボタンと切り替えボタンのみクリック可能にする
   if(name == "Rst_ALbTn" || name == "Yellow_ALbTn" || name == "Blue_ALbTn" || name == "Red_ALbTn")
     {
      ObjectSet(name, OBJPROP_SELECTABLE, true);
     }
   else
     {
      ObjectSet(name, OBJPROP_SELECTABLE, false);
     }
  }

//+------------------------------------------------------------------+