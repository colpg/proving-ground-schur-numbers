// For a fixed insertion position and colour, disjoint violations with the inserted
// position removed force distinct edits to the 538 original entries.
#include <array>
#include <vector>
#include <string>
#include <iostream>
#include <algorithm>
constexpr int N=539;
using T=std::array<int,3>;
int main(int argc,char**argv){
 bool certificates=argc==2&&std::string(argv[1])=="--certificate";
 if(argc>1&&!certificates)return 2;
 std::string w;std::cin>>w;if(w.size()!=538)return 2;
 for(char v:w)if(v<'1'||v>'6')return 2;
 for(int i=1;i<=538;i++)for(int j=i;i+j<=538;j++)if(w[i-1]==w[j-1]&&w[j-1]==w[i+j-1])return 2;
 int smallest=999;std::array<char,N+1> a{};
 for(int p=1;p<=N;p++){
  for(int x=1;x<=N;x++)if(x!=p)a[x]=w[x-1-(x>p)];
  std::vector<T> base,hit[6];
  for(int x=1;x<=N;x++)for(int y=x;x+y<=N;y++){
   int z=x+y;
   if(x==p||y==p||z==p){
    int colour=0;
    for(int v:{x,y,z})if(v!=p){if(colour&&colour!=a[v]){colour=-1;break;}colour=a[v];}
    if(colour>0)hit[colour-'1'].push_back({x,y,z});
   }else if(a[x]==a[y]&&a[y]==a[z])base.push_back({x,y,z});
  }
  for(int k=0;k<6;k++){
   int best=0;std::vector<T> picked;
   for(int mode=0;mode<4;mode++){
    bool used[N+1]={};int count=0;std::vector<T> choice;
    auto advance=[&](const std::vector<T>&v){
     for(int i=0;i<(int)v.size();i++){
      auto t=v[mode&1?v.size()-1-i:i];
      if(used[t[0]]||used[t[1]]||used[t[2]])continue;
      ++count;if(certificates&&choice.size()<28)choice.push_back(t);
      for(int x:t)if(x!=p)used[x]=true;
     }
    };
    if(mode<2){advance(hit[k]);advance(base);}else{advance(base);advance(hit[k]);}
    if(count>best){best=count;picked=std::move(choice);}
   }
   std::cout<<p<<" "<<k+1<<" "<<best<<" "<<base.size()+hit[k].size();
   if(certificates)for(T t:picked)std::cout<<" "<<t[0]<<" "<<t[1]<<" "<<t[2];
   std::cout<<"\n";
   smallest=std::min(smallest,best);
  }
 }
 std::cerr<<"least certified old edits "<<smallest<<"\n";
}
