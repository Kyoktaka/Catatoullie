// Level 3 keeps the supplied storyboard composition in a 1280 x 720 canvas.
MealModel meal=new MealModel();
PImage mealRoom,mealPaper,mealQuest,mealTask,mealGame,mealDrool,mealEating,mealFat,mealWrong,mealTop;
PImage[][] mealCoatImages=new PImage[5][3];
PImage[] mealFood=new PImage[5],mealHearts=new PImage[3];
PFont mealFont;
boolean mealAssetsReady=false,mealLists=true,mealSaved=false,mealHelp=false;
MealModel.Dish mealHeld=null,mealAnimated=null;
// A lower plate the player pressed. It stays in the stack; only pulling it costs a heart.
MealModel.Dish mealBlocked=null;
float mealGrabX,mealGrabY,mealFeedX,mealFeedY;
float mealOffsetX,mealOffsetY,mealHeldWidth=166,mealHeldHeight=112;
int mealPlacementMs=0;
MealModel.Dish mealSettling=null;
final float[] mealMovingRect=new float[4];
final MealModel.Dish[] mealDishes=MealModel.Dish.values();
final float[][] mealStackRects={{620,645,166,112},{620,584,166,112},{620,523,166,112},{620,462,166,112},{620,401,166,112}};
final float[] mealWaitingCat={485,235,260,310},mealFeedingCat={700,280,260,295},mealFinishedCat={545,255,270,310};
final float[][] mealSources={{255,520,145,115},{1090,612,200,122},{100,550,165,116},{1170,500,190,145},{390,610,165,126}};
final String[] mealNames={"Burger","Peach mango pie","Lumpia","Fried Chicken","Spaghetti"};
void initMealAssets(){
  if(mealAssetsReady)return;
  mealRoom=asset("LEVEL3/eating-bg.png");mealPaper=asset("LEVEL3/paper-list.png");
  mealQuest=asset("LEVEL3/level-info.png");mealTask=sprite("LEVEL3/buttons/Paper-task-list-button.png");mealGame=sprite("LEVEL3/buttons/Game-button.png");
  mealDrool=sprite("LEVEL3/drool-cat.png");mealEating=mealCatSprite("LEVEL3/eating-cat.png");mealFat=mealCatSprite("LEVEL3/fat-cat.png");
  mealCoatImages[0][0]=mealDrool;mealCoatImages[0][1]=mealEating;mealCoatImages[0][2]=mealFat;
  mealWrong=sprite("LEVEL3/wrong-stack-order-banner.png");mealTop=sprite("LEVEL3/top-plate-first-banner.png");
  String[] paths={"cooked-burger.png","cooked-peach-mango-pie.png","Lompia.png","Fried Tsiken.png","cooked-spaghetti.png"};
  for(int i=0;i<5;i++)mealFood[i]=sprite("LEVEL3/cooked-food/"+paths[i]);
  for(int i=0;i<3;i++)mealHearts[i]=asset("LEVEL3/hearts/PLAY (Animated) ("+(4-i)+").png");
  mealFont=createFont("Impact",24,false);mealAssetsReady=true;
}
void enterMeal(){
  if(!level2Unlocked()||cooking.progressMask()!=31)return;
  initMealAssets();clearKitchenInput();particles.clear();kitchenPops.clear();meal.restart();mealHeld=null;mealBlocked=null;mealAnimated=null;mealSettling=null;mealPlacementMs=0;mealLists=true;mealSaved=false;mealHelp=false;
  mealLastHearts=meal.hearts;mealLastPhase=meal.phase;mealCatBounce.snap(1);
  screen=LEVEL3_ENTRY;lastTick=millis();
}
void updateMeal(int delta){
  if(!meal.paused&&!mealHelp)mealPlacementMs=max(0,mealPlacementMs-delta);
  if(!mealHelp)meal.tick(delta);
  if(!meal.active()){mealHeld=null;mealBlocked=null;}
  if(meal.phase==MealModel.Phase.COMPLETED&&!mealSaved){mealSaved=true;finaleStarted=millis();saveProgress();playMeow();confetti(640,160,80,420);playSfx(SFX_WIN,0);flash(0xffffffff,.3);}
  // Every lost heart, from any input path, gets the same feedback.
  if(meal.hearts<mealLastHearts)mealMistakeFeel();
  if(meal.phase==MealModel.Phase.FAILED&&mealLastPhase!=MealModel.Phase.FAILED){playSfx(SFX_WRONG,0);addShake(.4);}
  mealLastHearts=meal.hearts;mealLastPhase=meal.phase;
  // Stack countdown ticks through its last five seconds.
  int seconds=ceil(meal.remainingMs/1000.0);
  if(meal.phase==MealModel.Phase.STACKING&&!meal.paused&&!mealHelp&&seconds<=5&&seconds>0&&liveFrame()&&seconds!=lastTickSecond){lastTickSecond=seconds;playSfx(SFX_TICK,1);}
}
int mealLastHearts=3;MealModel.Phase mealLastPhase=MealModel.Phase.INTRO;
Spring mealCatBounce=new Spring(1,300,12);
void mealMistakeFeel(){
  playSfx(SFX_WRONG,0);addShake(.35);flash(0xffda6555,.22);
  crumbs(607,53,14,0xffda6555);mealCatBounce.kick(-2.5*vfxAmount);
}
float[] mealStackBounds(int index){return mealStackRects[index];}
float[] mealCatBounds(){
  boolean finalCat=meal.phase==MealModel.Phase.COMPLETED;
  boolean eating=meal.phase==MealModel.Phase.EATING||meal.phase==MealModel.Phase.ENDING;
  return finalCat?mealFinishedCat:eating?mealFeedingCat:mealWaitingCat;
}
void mealImage(PImage img,float[] b){containImage(img,b[0]-b[2]/2,b[1]-b[3]/2,b[2],b[3]);}
boolean mealSpriteHit(PImage img,float[] b,float x,float y){
  if(img==null)return false;
  float s=min(b[2]/img.width,b[3]/img.height),left=b[0]-img.width*s/2,top=b[1]-img.height*s/2;
  float reach=(sensitivity-1)*12;
  if(x<left-reach||x>left+img.width*s+reach||y<top-reach||y>top+img.height*s+reach)return false;
  int px=floor((x-left)/s),py=floor((y-top)/s);
  img.loadPixels();
  if(px>=0&&py>=0&&px<img.width&&py<img.height&&(img.pixels[py*img.width+px]>>>24)>30)return true;
  if(reach<=0)return false;
  int radius=ceil(reach/s);
  for(int dy=-radius;dy<=radius;dy++)for(int dx=-radius;dx<=radius;dx++){
    int nx=px+dx,ny=py+dy;
    if(dx*dx+dy*dy<=radius*radius&&nx>=0&&ny>=0&&nx<img.width&&ny<img.height&&(img.pixels[ny*img.width+nx]>>>24)>30)return true;
  }
  return false;
}
void mealText(String value,float x,float y,float size,float maxWidth,int ink){
  pushStyle();textFont(language==3?uiFont:mealFont);fittedLabel(value,x,y,size,maxWidth,ink);popStyle();
}
void mealControl(String value,float x,float y,float w,float h){
  boolean live=liveFrame(),over=hit(x,y,w,h),down=over&&mousePressed&&live;
  if(over)wantHandCursor();
  float press=down?3:0,lift=over&&!down&&live?-2:0;
  pushStyle();noStroke();fill(0,70);rect(x+3,y+6,w,h,6);
  stroke(0xff211c14);strokeWeight(3);fill(over?0xffc99b23:0xffb8962f);rect(x,y+3+lift,w,h-3,6);
  fill(over?0xffffdf55:0xffedcd5e);rect(x,y+press+lift,w,h-4,6);
  noStroke();fill(255,90);rect(x+8,y+press+lift+4,w-16,3,2);
  mealText(value,x+w/2,y+(h-4)/2+press+lift,22,w-14,0xff211c14);popStyle();
}
void drawMealHelp(){
  pushStyle();noStroke();fill(0,200);rect(0,0,GAME_WIDTH,GAME_HEIGHT);
  stroke(0xff3f301e);strokeWeight(4);fill(0xffffefc9);rect(235,105,810,510,12);
  mealText("HOW TO PLAY",640,148,32,740,INK);
  textFont(uiFont);textAlign(LEFT,TOP);textSize(23);fill(INK);
  text("1",272,213);wrappedLabel("Drag dishes onto the stack in the left list's order.",310,210,670,23,28,INK);
  text("2",272,293);wrappedLabel("Then drag the top dish to the cat. Repeat until empty.",310,290,670,23,28,INK);
  text("3",272,373);wrappedLabel("Wrong order costs a heart. Stack before the timer ends.",310,370,670,23,28,INK);
  wrappedLabel("Help pauses the timer. Press H to open it again.",310,463,670,20,26,INK);
  mealControl("CLOSE",475,535,330,56);popStyle();
}
void drawMealPanel(boolean eating){
  float x=eating?890:40,y=75,w=330,h=330;
  pushStyle();if(eating&&meal.phase==MealModel.Phase.STACKING)tint(255,175);
  image(mealPaper,x,y,w,h);noTint();
  mealText(eating?"Eating order":"Stack order",x+174,y+25,22,270,INK);
  for(int row=0;row<5;row++){
    int dish=4-row;float cy=y+80+49*row;
    boolean done=eating?meal.eaten>row:meal.eaten>0||meal.size()>dish||meal.phase==MealModel.Phase.EATING||meal.phase==MealModel.Phase.ENDING||meal.phase==MealModel.Phase.COMPLETED;
    // The next dish to stack or eat gets a soft gold bar, so the list reads as a to-do list.
    boolean next=eating?meal.phase==MealModel.Phase.EATING&&meal.animationMs==0&&row==meal.eaten:meal.phase==MealModel.Phase.STACKING&&dish==meal.size();
    if(next){float glow=liveFrame()?.75+.25*sin(millis()*.006):1;noStroke();fill(GOLD,120*glow);rect(x+58,cy-20,240,40,12);}
    mealText(mealNames[dish],x+165,cy,28,210,INK);
    if(row==0||row==4)mealText((row==0)==eating?"start":"end",x+302,cy+15,17,54,INK);
    if(done){stroke(0xff398d35);strokeWeight(3);line(x+25,cy+14,x+32,cy+21);line(x+32,cy+21,x+46,cy+2);stroke(INK);strokeWeight(2);line(x+75,cy+2,x+277,cy+2);}
  }
  if(eating&&(meal.phase==MealModel.Phase.INTRO||meal.phase==MealModel.Phase.STACKING)){
    // Locked list: a paper veil keeps the lock off the dish names, so neither is hard to read.
    noStroke();fill(0xfff6e4a0,215);rect(x+16,y+48,w-32,h-66,10);
    containImage(lockImg,x+w/2-30,y+112,60,78);
    mealText("Unlocks after stacking",x+w/2,y+222,19,w-60,INK);
  }
  popStyle();
}
void drawLevel3Entry(){
  initMealAssets();if(meal.phase==MealModel.Phase.COMPLETED&&campaignComplete()){drawCampaignEnding();if(mealHelp)drawMealHelp();return;}
  pushStyle();imageMode(CORNER);rectMode(CORNER);noTint();image(mealRoom,0,0,GAME_WIDTH,GAME_HEIGHT);
  image(mealTask,28,18,260,54);
  if(language>0){noStroke();fill(0xffc7c7c7);rect(39,22,232,43);mealText("Full Course Meal",156,43,23,220,INK);}
  if(mealLists){drawMealPanel(false);drawMealPanel(true);}
  if(meal.phase!=MealModel.Phase.INTRO){
    if(meal.hearts>0)image(mealHearts[meal.hearts-1],505,20,205,67);
    if(meal.phase==MealModel.Phase.STACKING)mealText(tr("Stack time")+": "+ceil(meal.remainingMs/1000.0)+"s",607,111,23,240,INK);
  }
  float[] cat=mealCatBounds();
  PImage expression=mealCoatImage(meal.phase==MealModel.Phase.COMPLETED?2:meal.reactionMs>0||meal.animationMs>0?1:0);
  mealCatBounce.update(feelDt);
  float bounce=liveFrame()?constrain(mealCatBounce.value,.8,1.2):1,breathe=liveFrame()?1+.01*sin(millis()*.004)*vfxAmount:1;
  // Squash-and-stretch around the cat's feet: a gulp squashes, a mistake recoils.
  pushMatrix();translate(cat[0]+cat[2]/2,cat[1]+cat[3]);scale(1/sqrt(bounce),bounce*breathe);translate(-(cat[0]+cat[2]/2),-(cat[1]+cat[3]));
  containImage(expression,cat[0],cat[1],cat[2],cat[3]);popMatrix();
  if(meal.phase==MealModel.Phase.INTRO||meal.phase==MealModel.Phase.STACKING){
    for(MealModel.Dish dish:mealDishes)if(!meal.contains(dish)&&mealHeld!=dish)mealImage(mealFood[dish.ordinal()],mealSources[dish.ordinal()]);
  }
  for(int i=0;i<meal.size();i++){
    MealModel.Dish dish=meal.at(i);if(dish==mealHeld)continue;
    float[] b=mealStackBounds(i);
    if(dish==mealSettling&&mealPlacementMs>0){
      arrayCopy(b,mealMovingRect);mealMovingRect[1]-=sin(PI*mealPlacementMs/180.0)*7*vfxAmount;mealImage(mealFood[dish.ordinal()],mealMovingRect);
    }else if(dish==mealBlocked&&liveFrame()){
      arrayCopy(b,mealMovingRect);mealMovingRect[0]+=sin(millis()*.05)*3*vfxAmount;mealImage(mealFood[dish.ordinal()],mealMovingRect);
    }else mealImage(mealFood[dish.ordinal()],b);
  }
  if(mealHeld!=null){
    mealMovingRect[0]=mouseX+mealOffsetX;mealMovingRect[1]=mouseY+mealOffsetY;mealMovingRect[2]=mealHeldWidth;mealMovingRect[3]=mealHeldHeight;
    drawKitchenHeldPaw(mealMovingRect[0],mealMovingRect[1],mealFood[mealHeld.ordinal()],mealHeldWidth,mealHeldHeight,false);
    mealImage(mealFood[mealHeld.ordinal()],mealMovingRect);
    drawKitchenHeldPaw(mealMovingRect[0],mealMovingRect[1],mealFood[mealHeld.ordinal()],mealHeldWidth,mealHeldHeight,true);
  }
  if(mealAnimated!=null&&meal.animationMs>0){
    float t=constrain((800-meal.animationMs)/800.0,0,1);
    if(meal.phase==MealModel.Phase.ENDING)t=constrain((2200-meal.animationMs)/800.0,0,1);
    if(t<1){float eased=t*t*(3-2*t),size=1-eased*.8;mealMovingRect[0]=lerp(mealFeedX,cat[0]+cat[2]/2,eased);mealMovingRect[1]=lerp(mealFeedY,cat[1]+cat[3]*.4,eased);mealMovingRect[2]=166*size;mealMovingRect[3]=112*size;mealImage(mealFood[mealAnimated.ordinal()],mealMovingRect);}
  }
  if(meal.reactionMs>0){containImage(meal.phase==MealModel.Phase.STACKING?mealWrong:mealTop,390,150,500,88);if(language>0){noStroke();fill(0xffbd2726);rect(465,170,400,42);mealText(meal.phase==MealModel.Phase.STACKING?"Wrong stack order!":"Top plate first!",665,190,24,390,0xffffefc1);}}
  if(meal.phase==MealModel.Phase.INTRO){image(mealQuest,430,77,430,220);image(mealGame,490,547,235,72);if(language>0){noStroke();fill(0xffffd527);rect(458,98,375,184);mealText("HOW TO PLAY",645,134,26,340,INK);textFont(uiFont);wrappedLabel("Stack the meal, and then eat to your fill!",485,166,320,22,27,INK);fill(0xffc7c7c7);rect(508,558,200,51);mealText("PLAY",607,581,25,180,INK);}
    mealControl("LEVELS",475,632,330,50);mealControl("HELP",40,632,260,50);}
  else if(meal.phase==MealModel.Phase.ENDING){
    float fade=sin(constrain((2200-meal.animationMs)/2200.0,0,1)*PI)*210;
    noStroke();fill(255,fade);rect(0,0,GAME_WIDTH,GAME_HEIGHT);
  }else if(meal.phase==MealModel.Phase.COMPLETED){mealControl("LEVELS",475,643,330,50);mealControl("RESTART",850,643,260,50);}
  else if(meal.phase==MealModel.Phase.FAILED||meal.paused){
    noStroke();fill(0,150*overlayFade());rect(0,0,GAME_WIDTH,GAME_HEIGHT);
    fill(0,100);rect(417,179,460,500,14);fill(0xffedcd5e);stroke(INK);strokeWeight(4);rect(410,170,460,500,14);
    noStroke();fill(meal.paused?0xffc99b23:0xffda6555);rect(414,174,452,8,4);
    mealText(meal.paused?"PAUSED":meal.hearts==0?"No hearts left":"Time is up",640,240,30,430,INK);
    mealControl(meal.paused?"RESUME":"TRY AGAIN",475,320,330,55);
    if(meal.paused)mealControl("RESTART",475,390,330,55);
    mealControl("LEVELS",475,meal.paused?460:405,330,55);
    mealControl("HELP",475,meal.paused?530:490,330,55);
    if(meal.paused)drawStageSensitivity(450,601,INK);
  }else{mealControl("PAUSE",1080,18,170,46);mealControl("HELP",900,18,155,46);}
  if(mealHelp)drawMealHelp();
  popStyle();
}
boolean mealMousePressed(){
  if(screen!=LEVEL3_ENTRY)return false;
  if(mealHelp){if(hit(475,535,330,56))mealHelp=false;return true;}
  if(meal.phase==MealModel.Phase.INTRO){
    if(hit(490,547,235,72)){meal.begin();lastTick=millis();}
    else if(hit(475,632,330,50))openWorldSelection();
    else if(hit(40,632,260,50)){mealHelp=true;mealHeld=null;}
    else if(hit(28,18,260,54))mealLists=!mealLists;
    return true;
  }
  if(meal.phase==MealModel.Phase.COMPLETED){if(campaignComplete()){if(hit(96,566,220,52))goMenu();else if(hit(336,566,220,52))openWorldSelection();else if(hit(860,650,220,52))enterMeal();}else if(hit(475,643,330,50))openWorldSelection();else if(hit(850,643,260,50))enterMeal();return true;}
  if(meal.paused||meal.phase==MealModel.Phase.FAILED){
    if(meal.paused&&stageSensitivityMouse(450,601))return true;
    if(hit(475,320,330,55)){if(meal.paused){meal.paused=false;lastTick=millis();}else enterMeal();}
    else if(meal.paused&&hit(475,390,330,55))enterMeal();
    else if(hit(475,meal.paused?460:405,330,55))openWorldSelection();
    else if(hit(475,meal.paused?530:490,330,55)){mealHelp=true;mealHeld=null;}
    return true;
  }
  if(meal.phase==MealModel.Phase.ENDING)return true;
  if(hit(1080,18,170,46)){meal.paused=true;mealHeld=null;return true;}
  if(hit(900,18,155,46)){mealHelp=true;mealHeld=null;return true;}
  if(hit(28,18,260,54)){mealLists=!mealLists;return true;}
  if(!meal.active())return true;
  mealGrabX=mouseX;mealGrabY=mouseY;
  if(meal.phase==MealModel.Phase.STACKING){
    for(MealModel.Dish dish:mealDishes)if(!meal.contains(dish)&&mealSpriteHit(mealFood[dish.ordinal()],mealSources[dish.ordinal()],mouseX,mouseY)){mealHeld=dish;break;}
  }else{
    for(int i=meal.size()-1;i>=0;i--){
      MealModel.Dish dish=meal.at(i);
      if(mealSpriteHit(mealFood[dish.ordinal()],mealStackBounds(i),mouseX,mouseY)){
        // A lower plate wobbles in place. The heart is lost only if the player pulls it.
        if(dish==meal.top())mealHeld=dish;else{mealBlocked=dish;playSfx(SFX_PICKUP,0);}break;
      }
    }
  }
  if(mealHeld!=null){
    playSfx(SFX_PICKUP,0);
    float[] origin=meal.phase==MealModel.Phase.STACKING?mealSources[mealHeld.ordinal()]:mealStackBounds(meal.size()-1);
    mealOffsetX=origin[0]-mouseX;mealOffsetY=origin[1]-mouseY;mealHeldWidth=origin[2];mealHeldHeight=origin[3];
  }
  return true;
}
void mealMouseReleased(){
  if(screen==LEVEL3_ENTRY&&mealBlocked!=null){
    mealBlocked=null;
    if(!mealHelp&&meal.active()){
      if(dist(mouseX,mouseY,mealGrabX,mealGrabY)>=18){meal.mistake();playMeow();}
      else notifyPlayer("Top plate first! Grab the plate on top.");
    }
    return;
  }
  if(screen!=LEVEL3_ENTRY||mealHelp||mealHeld==null)return;
  MealModel.Dish selected=mealHeld;mealHeld=null;
  int delta=max(0,millis()-lastTick);lastTick=millis();updateMeal(delta);
  if(!meal.active()||dist(mouseX,mouseY,mealGrabX,mealGrabY)<18)return;
  boolean accepted=false;int hearts=meal.hearts;
  if(meal.phase==MealModel.Phase.STACKING){accepted=meal.place(selected,sensitiveHit(465,330,310,380));if(accepted){mealSettling=selected;mealPlacementMs=180;}}
  else if(meal.phase==MealModel.Phase.EATING){float[] cat=mealCatBounds();accepted=meal.feed(selected,sensitiveHit(cat[0],cat[1],cat[2],cat[3]));if(accepted){mealAnimated=selected;mealFeedX=mouseX+mealOffsetX;mealFeedY=mouseY+mealOffsetY;}}
  if(accepted){
    burst(mouseX,mouseY,18,0xffc08e3a);playUiSound();
    if(mealAnimated==selected&&meal.phase!=MealModel.Phase.STACKING){
      // Fed: chomp, crumbs and hearts at the mouth, and a happy gulp.
      float[] cat=mealCatBounds();playMeow();playSfx(SFX_CHOMP,0);
      crumbs(cat[0]+cat[2]/2,cat[1]+cat[3]*.4,12,0xffc08e3a);heartPuff(cat[0]+cat[2]/2,cat[1]+cat[3]*.25,4);mealCatBounce.kick(3*vfxAmount);
    }else{
      // Stacked: a plate lands with a thud and a puff.
      float[] b=mealStackBounds(max(0,meal.size()-1));playSfx(SFX_THUD,0);dustPuff(b[0],b[1]+b[3]*.3,7);addShake(.05);
    }
  }
  else if(hearts!=meal.hearts)playMeow();
}
boolean mealKeyPressed(){
  if(screen!=LEVEL3_ENTRY)return false;
  if(key=='h'||key=='H'){if(meal.phase!=MealModel.Phase.ENDING){mealHelp=!mealHelp;mealHeld=null;lastTick=millis();}return true;}
  if(mealHelp){if(key==ESC){key=0;mealHelp=false;lastTick=millis();}return true;}
  if(meal.paused&&stageSensitivityKey())return true;
  if((key=='r'||key=='R')&&(meal.paused||meal.phase==MealModel.Phase.FAILED||meal.phase==MealModel.Phase.COMPLETED)){enterMeal();return true;}
  if(key==ESC){key=0;mealHeld=null;
    if(meal.phase==MealModel.Phase.INTRO||meal.phase==MealModel.Phase.COMPLETED||meal.phase==MealModel.Phase.FAILED)openWorldSelection();
    else if(meal.phase!=MealModel.Phase.ENDING){meal.paused=!meal.paused;lastTick=millis();}
  }
  return true;
}
