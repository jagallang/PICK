class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  # Enums
  enum :role, { parent: 0, admin: 1 }

  # Associations
  has_many :children, dependent: :destroy
  has_many :reviews, dependent: :destroy
  has_many :community_posts, dependent: :destroy
  has_many :comments, dependent: :destroy

  # Validations
  validates :name, presence: true
  validates :email, presence: true, uniqueness: true

  # Scopes
  scope :parents, -> { where(role: 'parent') }
  scope :admins, -> { where(role: 'admin') }

  # Methods
  def display_name
    name.presence || email.split('@').first
  end
end
